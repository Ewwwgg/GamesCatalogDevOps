"""Notify the class chat after the workflow has published the image."""

import json
import os
import re
import subprocess
import urllib.error
import urllib.request


def message_payload(chat_id, repository, number, author, commit_link):
    # No parse_mode: the commit author's display name is always literal text.
    author = " ".join(author.split())[:240] or "невідомий"
    return {
        "chat_id": chat_id,
        "text": (
            f"✅ Збірка та публікація успішні\n"
            f"Репозиторій: {repository}\n"
            f"Номер збірки: {number}\n"
            f"Автор коміту: {author}\n"
            f"Коміт: {commit_link}\n"
            f"Статус: success"
        ),
    }


def main():
    token = os.environ.get("TELEGRAM_BOT_TOKEN", "")
    chat_id = os.environ.get("TELEGRAM_CHAT_ID", "")
    if not re.fullmatch(r"[0-9]+:[A-Za-z0-9_-]+", token) or not chat_id.strip():
        raise SystemExit(
            "Set valid TELEGRAM_BOT_TOKEN and TELEGRAM_CHAT_ID repository secrets. "
            "The Docker image was published, but no notification was sent."
        )

    repository = os.environ["GITHUB_REPOSITORY"]
    number = os.environ["GITHUB_RUN_NUMBER"]
    sha = os.environ["GITHUB_SHA"]
    server = os.environ["GITHUB_SERVER_URL"].rstrip("/")
    author = subprocess.check_output(
        ["git", "show", "-s", "--format=%an", sha], encoding="utf-8", errors="replace"
    ).strip()
    data = message_payload(chat_id, repository, number, author, f"{server}/{repository}/commit/{sha}")
    request = urllib.request.Request(
        f"https://api.telegram.org/bot{token}/sendMessage",
        data=json.dumps(data, ensure_ascii=False).encode("utf-8"),
        headers={"Content-Type": "application/json; charset=utf-8"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            result = json.loads(response.read(131072))
    except urllib.error.HTTPError as error:
        # The URL and response body are not logged: the URL contains the token.
        raise SystemExit(f"Telegram rejected the notification (HTTP {error.code}).") from None
    except (OSError, ValueError):
        raise SystemExit("Could not confirm the Telegram notification.") from None

    if not isinstance(result, dict) or result.get("ok") is not True:
        raise SystemExit("Telegram did not confirm that the notification was sent.")
    print("Telegram confirmed the notification.")


if __name__ == "__main__":
    main()
