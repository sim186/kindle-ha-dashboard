#!/bin/sh
DIR=/mnt/us/extensions/hadash
[ -f $DIR/loop.pid ] && kill $(cat $DIR/loop.pid) 2>/dev/null
rm -f $DIR/loop.pid
lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
lipc-set-prop com.lab126.pillow disableEnablePillow enable 2>/dev/null
start framework >/dev/null 2>&1
