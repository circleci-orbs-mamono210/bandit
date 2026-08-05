"""Fixture that black leaves untouched with the default parameters."""


def build_greeting(name: str, punctuation: str = "!") -> str:
    return f"Hello, {name}{punctuation}"


GREETINGS = [build_greeting("world"), build_greeting("black", punctuation="?")]
