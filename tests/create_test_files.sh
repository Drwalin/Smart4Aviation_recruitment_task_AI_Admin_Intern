#!/bin/bash

mkdir -p logs
touch -d "1 days ago" logs/l1.log
touch -d "5 days ago" logs/l5.log
touch -d "10 days ago" logs/l10.log
touch -d "10 days ago + 1 minutes" logs/l10.2.log
touch -d "11 days ago" logs/l11.log
touch -d "12 days ago" logs/l12.log

