#!/bin/zsh
# prep_simulator.sh <udid> <lang> <locale>: shutdown, set language, boot on the 09:41 time zone (iOS reads GMT+hhmm as UTC+hh:mm), status bar, location
U=$1; L=$2; LOC=$3
off=$(python3 -c "
import datetime as d;n=d.datetime.utcnow();o=(9*60+41)-(n.hour*60+n.minute)
o=o-1440 if o>840 else (o+1440 if o<-720 else o)
print(('+' if o>=0 else '-')+'%02d%02d'%(abs(o)//60,abs(o)%60), o)")
TZS="GMT${off% *}"; MIN=${off#* }
xcrun simctl shutdown $U 2>/dev/null
xcrun simctl boot $U 2>/dev/null; xcrun simctl bootstatus $U >/dev/null
xcrun simctl spawn $U defaults write -g AppleLanguages -array $L
xcrun simctl spawn $U defaults write -g AppleLocale $LOC
xcrun simctl shutdown $U
SIMCTL_CHILD_TZ=$TZS xcrun simctl boot $U; xcrun simctl bootstatus $U >/dev/null
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
xcrun simctl privacy $U grant location com.uriphium.TianganDizhi 2>/dev/null
LON=$(python3 -c "print(round($MIN/60*15,2))")
xcrun simctl location $U set 37.5,$LON
echo "$U $L TZ=$TZS lon=$LON"
