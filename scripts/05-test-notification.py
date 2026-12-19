"""Exercise the notification payload and failure handling without contacting Telegram."""

import importlib.util
import json
import os
from pathlib import Path
import unittest
from unittest.mock import MagicMock, patch
import urllib.error


spec = importlib.util.spec_from_file_location(
    "notify_telegram", Path(__file__).with_name("05-notify-telegram.py")
)
notify = importlib.util.module_from_spec(spec)
spec.loader.exec_module(notify)
TEST_ENV = {
    "TELEGRAM_BOT_TOKEN": "123:example-only",
    "TELEGRAM_CHAT_ID": "-100001",
    "GITHUB_REPOSITORY": "example/GamesCatalogDevOps",
    "GITHUB_RUN_NUMBER": "37",
    "GITHUB_SHA": "a" * 40,
    "GITHUB_SERVER_URL": "https://github.com",
}


class NotificationTests(unittest.TestCase):
    def test_no_request_when_secrets_missing(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(
            notify.urllib.request, "urlopen"
        ) as open_url:
            with self.assertRaisesRegex(SystemExit, "repository secrets"):
                notify.main()
            open_url.assert_not_called()

    @patch.dict(os.environ, TEST_ENV, clear=True)
    @patch.object(notify.subprocess, "check_output", return_value='Леся & "<приклад>"\n')
    @patch.object(notify.urllib.request, "urlopen")
    def test_post_has_literal_metadata(self, open_url, git_show):
        response = MagicMock()
        response.__enter__.return_value.read.return_value = b'{"ok":true}'
        open_url.return_value = response
        with patch("builtins.print") as log:
            notify.main()
        log.assert_called_once_with("Telegram confirmed the notification.")
        self.assertEqual(git_show.call_args.args[0], ["git", "show", "-s", "--format=%an", "a" * 40])
        request = open_url.call_args.args[0]
        self.assertEqual(request.method, "POST")
        data = json.loads(request.data)
        self.assertEqual(data["chat_id"], "-100001")
        self.assertNotIn("parse_mode", data)
        self.assertIn('Автор коміту: Леся & "<приклад>"', data["text"])
        self.assertIn("Номер збірки: 37", data["text"])
        self.assertIn("Статус: success", data["text"])
        self.assertIn("https://github.com/example/GamesCatalogDevOps/commit/" + "a" * 40, data["text"])

    @patch.dict(os.environ, TEST_ENV, clear=True)
    @patch.object(notify.subprocess, "check_output", return_value="Автор")
    @patch.object(notify.urllib.request, "urlopen")
    def test_http_failure_does_not_reveal_url_or_body(self, open_url, _git_show):
        open_url.side_effect = urllib.error.HTTPError(
            "https://api.telegram.org/bot123:example-only/sendMessage",
            403,
            "Sensitive response",
            {},
            None,
        )
        with self.assertRaises(SystemExit) as caught:
            notify.main()
        self.assertEqual(str(caught.exception), "Telegram rejected the notification (HTTP 403).")

    @patch.dict(os.environ, TEST_ENV, clear=True)
    @patch.object(notify.subprocess, "check_output", return_value="Автор")
    @patch.object(notify.urllib.request, "urlopen")
    def test_api_failure_in_successful_http_response(self, open_url, _git_show):
        response = MagicMock()
        response.__enter__.return_value.read.return_value = b'{"ok":false}'
        open_url.return_value = response
        with self.assertRaisesRegex(SystemExit, "did not confirm"):
            notify.main()


if __name__ == "__main__":
    unittest.main()
