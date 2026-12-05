import json

from app.handler import handler


def test_handler_returns_greeting() -> None:
    response = handler({"name": "team"}, None)
    assert response["statusCode"] == 200
    assert json.loads(response["body"]) == {"message": "Hello, team"}
