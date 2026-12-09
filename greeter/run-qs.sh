#!/usr/bin/env bash
# Runs the Quicky Quickshell greeter in the foreground and immediately quits MangoWM
# once Quickshell exits after Greetd.launch(), so greetd starts the user's session cleanly.

set -u

qs -p /usr/share/quicky-greeter >/dev/null 2>&1 || true

# Terminate greeter's MangoWM compositor immediately so greetd hands off to the user session.
mmsg dispatch quit >/dev/null 2>&1 || true
sleep 0.1
pkill -u "$(id -u)" -x mango >/dev/null 2>&1 || true
