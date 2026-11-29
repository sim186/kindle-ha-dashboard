#!/bin/sh
DIR=/mnt/us/extensions/hadash
if [ -f $DIR/loop.pid ] && kill -0 $(cat $DIR/loop.pid) 2>/dev/null; then exit 0; fi
stop framework >/dev/null 2>&1
sleep 2
eips -c
eips 2 30 "Loading Home Assistant dashboard..."
setsid sh $DIR/bin/loop.sh </dev/null >/dev/null 2>&1 &
