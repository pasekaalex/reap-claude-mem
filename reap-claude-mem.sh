#!/bin/sh
# reap-claude-mem.sh — clear leaked claude-mem worker subprocesses.
#
# Why: claude-mem 9.0.12's worker daemon spawns headless `claude` summarizer
# subprocesses (and duplicate chroma procs) that never exit, slowly eating RAM.
# This kills ONLY those leaked children of the claude-mem daemon — never your
# interactive Claude sessions (they aren't children of the daemon).
#
# Safe to run anytime. The real fix is upgrading claude-mem to 13.x or newer,
# after which this is no longer needed.
#
# Usage:  sh reap-claude-mem.sh

echo "=== BEFORE ==="; free -h | sed -n '1,3p'

DAEMONS=$(pgrep -f 'worker-service\.cjs.*--daemon' 2>/dev/null)
if [ -z "$DAEMONS" ]; then echo "(no claude-mem daemon running — nothing to reap)"; exit 0; fi

# Build kill set: stream-json summarizers + chroma-mcp procs that are children
# of any claude-mem daemon, plus the chroma procs' own children.
: > /tmp/_cmreap.txt
for d in $DAEMONS; do
  ps -eo pid,ppid,args | awk -v d="$d" '$2==d && /output-format stream-json/ {print $1}' >> /tmp/_cmreap.txt
  UV=$(ps -eo pid,ppid,args | awk -v d="$d" '$2==d && /chroma-mcp/ {print $1}')
  echo "$UV" >> /tmp/_cmreap.txt
  echo "$UV" | while read u; do [ -n "$u" ] && pgrep -P "$u" 2>/dev/null; done >> /tmp/_cmreap.txt
done
sort -u /tmp/_cmreap.txt | grep -E '^[0-9]+$' > /tmp/_cmreap2.txt && mv /tmp/_cmreap2.txt /tmp/_cmreap.txt

N=$(grep -c . /tmp/_cmreap.txt)
echo "leaked procs to reap: $N"
[ "$N" -eq 0 ] && { echo "(nothing leaked right now)"; exit 0; }

# Graceful TERM, brief grace, then KILL survivors.
while read p; do [ -n "$p" ] && kill -TERM "$p" 2>/dev/null; done < /tmp/_cmreap.txt
sleep 4
while read p; do [ -n "$p" ] && kill -0 "$p" 2>/dev/null && kill -KILL "$p" 2>/dev/null; done < /tmp/_cmreap.txt

echo "=== AFTER ==="; free -h | sed -n '1,3p'
echo "done — reaped $N leaked claude-mem worker procs"
