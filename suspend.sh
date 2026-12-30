#!/bin/sh
# Suspends the computer with the session locked. What suspends it in another way, such as closing the lid, is locked by usage-watch.py;
# from here, if it cannot be locked it does not suspend.
"$(dirname "$0")/lock.sh" wait && systemctl suspend
