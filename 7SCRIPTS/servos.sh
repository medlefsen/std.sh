#!/bin/bash
# Généré automatiquement par 3src le 202502101643

source /var/www/3src/src/vendor/4liod/color.inc

#!/bin/bash -x
#installer plusieurs système simultanément sans conflit de variable possible
#enregistrer les fonctions d'un script bash
machine() {
# Initialise les dualités, 18 opérations machines
declare -a OPER_menu=( "embed" "place" "init" "signe" "select" "look" "garde" "abuse" "versa" )

declare -a OPER_embed=( "embed" "=> >=" "1 2" "Fonctionne Programme" "functions machine" "$embed" )
declare -a OPER_place=( "=+ +=" "23 19" "Déplace Ajoute" "deplace ajout" "$place" )
declare -a OPER_init=( "-> >-" "7 11" "Inscrit Souscrit" "inscrit souscrit" "$init" )
declare -a OPER_signe=( "+> >+" "13 17" "Assigne Consigne" "assigne consigne" "$signe" )
declare -a OPER_select=( "<= =<" "29 31" "Sélectionne Désélectionne" "select deselect" "$select" )
declare -a OPER_look=( "=- -=" "5 3" "Ignore Considére" "ignore considere" "$look" )
declare -a OPER_garde=( "<+ +<" "51 47" "Enregistre Sauvegarde" "enregistre sauve" "$garde" )
declare -a OPER_abuse=( "<- -<" "39 37" "Efface Archive" "enleve conserve" "$abuse")
declare -a OPER_versa=( "+- -+" "43 41" "Renverse Inverse" "renverse inverse" "$versa" )

OPER_thread="embed"

}
datefile() {
for i in $DATEFILE ; do
echo '# '`cat $sourcedir/codes/lastrun`'' >> "$checkfile"
done
}

operations() {
#DATA="pile => positive +> ground <= [GROUND] -> shortcut <+ [SHORTCUT] =- negative <- [NEGATIVE] "
case $OPER_thread in
embed)
PS3='Fonction par défaut: ?'
select NEWINSTALL in Oui Non
do
if [ "$NEWINSTALL" = "Oui" ]; then
cp $MSTRAPSOURCE $MSTRAPSOURCE.save
rm $MSTRAPSOURCE
break
elif [ "$NEWINSTALL" = "Non" ]; then
break
else
print 'Choix invalide'
fi
done

set
;;
esac
}

index_function() {
#doit assigner le fichier fnc, incrémenter BINDEX et inscrire FINDEX

if [ ! -z "${OUTFUNCTION[${#OUTFUNCTION[@]}]}" ]; then
FNCTARGET=OUT
elif [ ! -z "${INFUNCTION[${#INFUNCTION[@]}]}" ]; then
FNCTARGET=IN
else
FNCTARGET=MODULE
fi

if [ ! -z "$FNCEND" ]; then
FNCSTATUS=CLOSE
elif [ ! -z "$FNCBRACE" ]; then
FNCSTATUS=OPEN
else
FNCSTATUS=MODULE
fi

case $FNCSTATUS in
OPEN)
for indexfile in $FNCFILE ; do
operations
INFUNCTION[${#INFUNCTION[@]}]=$FNCBRACE
LIBRARYFILE=''$sourcedir'/functions/'$indexfile''
INDEXFILE=''$sourcedir'/functions/'$indexfile'_'$script''
if [ -f "$INDEXFILE" ]; then
CODENBR=0
while [ -f "$INDEXFILE" ]; do
CODENBR=$(($CODENBR+1))
INDEXFILE=''$sourcedir'/codes/'$indexfile'_'$script''$CODENBR''

if [ "$CODENBR" -eq "100"]; then
INDEXFILE=''$sourcedir'/functions/'$indexfile''
fi
done
echo "$indexfile() {
. \"../codes/$indexfile"_"$script$CODENBR\"
}
" > ''$sourcedir'/functions/'$indexfile'_code'
fi
if [ -f "$LIBRARYFILE" ]; then
echo ''$indexfile'() {' >> "$INDEXFILE"
fi
if [ -f $sourcedir/$MODULEFILE ]; then
echo ''$indexfile'() {' >> "$sourcedir/$MODULEFILE"
fi
echo 'FINDEX=$(($FINDEX+'${PROCESSUS[$PINDEX]}'' >> "$INDEXFILE"
DATEFILE=$INDEXFILE
datefile
processus
done
;;
CLOSE)
;;
MODULE)
case $FNCTARGET in
IN)
echo ''$FNCLINE'' >> "$INDEXFILE"
echo ''$FNCLINE'' >> "$LIBRARYFILE"
;;
OUT)
;;
MODULE)
echo ''$FNCLINE'' >> "$MODULEFILE"
;;
esac
;;

esac

}

processus() {
FINDEX=$(($FINDEX+))

}
codes() {
for fncaccess in $FNCACCESS ; do
EXTFNC=0
for fncoutfile in $( ls $sourcedir/fonctions/ ) ; do
if [ "fncaccess" = "fncoutfile" ]; then
EXTFNC=1
FNCOUTFILES="`echo ''$FNCOUTFILES''|sed 's/ '"$fncoutfile"' / /g'`"
FNCOUTFILES="$FNCOUTFILES $fncoutfile "
#maximum de 99 codes différents pour chaque fonction répertorié dans .code au besoin
if [ -d $sourcedir/codes/$fncoutfile/$script/ ]; then
for fncprogfile in $( ls $sourcedir/codes/$fncoutfile/$script/|sed 's/.code.. / /g'|grep -v ".code " ) ; do
if [ "fncprogfile" = "fncoutfile" ]; then
FNCPROG="$FNCPROG $fncprogfile "
fi
done
else
FNCEMBED="$FNCEMBED $fncoutfile "
fi
fi
if [ -z "$EXTFNC" ]; then
#cette fonction n'est pas dans la bibliothèque
NEWFNC="$NEWFNC $fncaccess "
fi
done
done
}

init_functions() {
#usage: init_functions script1 script2 script3 script_to_run
OPER_inittab=( "INIT" "4" "Initie" "inittab" "$inittab" )
OPER_database=( "DATA" "6" "Traite" "database" "$database" )

#instrumente les fonctions en cours d'utilisation
date > $sourcedir/codes/lastrun
while [ -n "$1"]; do
INFILES="$INFILES $1 "
shift
if [ -z "$2" ]; then
script=$1
fi
done
#Détermine toutes les fonctions intrinsèques
for infile in $INFILES ;do
if [ -f "$infile" ]; then
while read line ;do
#faire une function pour chercher des nouveaux appels
#la function doit remplir FNCNEED et MISSFNC
INTRINSEQ="`echo ''$line''|sed 's/function //'|awk '{print $1}'|grep "()"|sed 's/()//'`"
if [ ! -z "$INTRINSEQ" ]; then
FNCINFILES="$FNCINFILES $INTRINSEQ "

if [ "$infile" = "$script" ]; then
FNCNEED="$FNCNEED $INTRINSEQ "
fi
fi
done < "$infile"
else
UNFOUNDFILES="$UNFOUNDFILE $infile "
fi
done

#TODO: Preparer une fonction pour gérer l'accès
FNCACCESS="$NEWFNC $FNCINFILES "
#trouve tous les fichiers de fonctions présent
codes
#détermine toutes les fonctions qui sont présente et demandé
for fncin in $FNCNEED ; do
MISSFNC=1
#toute les fonctions demandé et ceux determiné manquante dans le script a faire tourner
for fncaccess in $FNCACCESS ; do
#toutes les fonctions dans le script a faire tourner, les scripts en arguments et les nouvelles fonctions et ceux déterminés manquantes
if [ "$fncin" = "$fncnaccess" ]; then
#une fonction existe deja
FNCFILE="`echo ''$FNCFILE''|sed 's/ '"$fncaccess"' / /g'`"
FNCFILE="$FNCFILE $fncaccess "
MISSFNC=0
fi

while [ ! -z "$MISSFNC" ]; do
for fncout in $FNCOUTFILES ; do
if [ "$fncout" = "$fncneed" ]; then
FNCDEP="`echo ''$FNCDEP''|sed 's/ '"$fncout"' / /g'`"
FNCDEP="$FNCDEP $fncout "
MISSFNC=0
fi
done
if [ ! -z "$MISSFNC" ]; then
MISSINGFNC="$MISSINGFNC $fncin "
break
fi
done

done
#
for fncfile in $FNCFILE ; do
for newfnc in $NEWFNC ; do
if [ "$fncdep" = "$fncfile" ]; then
modules $newfnc
fi
done
done

done
}
modules() {
#Déterminer le module actuel,
#pour tous les fichiers de fonctions qui sont demandé et présent
while [ -n "$1" ]; do

for fncfile in $INDEXFILE ; do
#avec des INDEXFILE, on lance fonction() avec les traces de INDEXFILE
if [ -z "$FNCNEED" ]; then
#les besoins sont vides, on a soit terminé ou on commence
FNCNEED="$* $fncfile "
else
#
#TODO:enregistrer les arguments
FNCNEED="$FNCNEED $fncfile "
fi
functions $FNCNEED
done
done
}

functions() {
#Recherche les fonctions demandé et dépendante et créer des fichiers pour chaque fonctions trouvés dans $sourcedir
while [ -n "$1" ]; do
if [ -z "$2" ] | [ -z "$FNCNEED"]; then
#on a traité toute les fonctions nécessaire
script=$1
shift
break
fi
done

#On peut eviter beaucoup d'itérations rapidement avec set et sed
while read line ; do
FNCLINE=$line
FNCEND="`echo ''$FNCTRACE''|awk '{print $1}'|grep "}"`"
FNCBRACE="`echo ''$FNCTRACE''|sed 's/function //'|awk '{print $1}'|grep "()"|sed 's/()//'`"
index_function
if [ ! -z "$OUTFUNCTION" ]; then

#On doit parcourir tous les fichiers de fonctions demandé
for fncdepend in $FNCNEED $FNCDEP ; do
#chaque ligne doit être examiné pour trouvé des dépendances ou des besoins
FNCTRACE="`echo ''$line''|grep "$fncdepend"`"
if [ ! -z "$FNCTRACE" ]; then
#on a trouvé une trace de function
FNCFOUND="$FNCFOUND $fncdepend "
fi
done
if [ ! -z "$FNCFOUND" ]; then
#on a trouvé une ou plusieurs traces de functions
echo "Fonction nécessaire"
if [ ! -z "$FNCBRACE" ]; then
# c'est une nouvelle fonction nécessaire
declare -a INFUNCTION
INFUNCTION[${#INFUNCTION[@]}]=$FNCBRACE
FNCFILE="$FNCFILE ${INFUNCTION[${#INFUNCTION[@]}]}"
FNCNEED="`echo ''$FNCNEED''|sed 's/ '"$FNCFILE"' / /g'`"

#on enregistre la fonction
index_function
fi
fi
elif [ ! -z "$INFUNCTION" ]; then
# c'est un appel à une ou plusieurs fonction nécessaire ou dépendante
for fncfound in $FNCFOUND ; do
INDOING=0
#pour chaque fonctions trouvé qu'on a jamais trouvé avant, on vérifie que nous sommes pas deja dedans
for infunction in $INFUNCTION ; do
if [ "$infunction" = "$fncfound" ]; then
#on a deja traité cette fonction
INDOING=1
fi
done
#c'est une fonction dépendante
if [ ! -z "$INDOING" ]; then
FNCFOUND="`echo ''$FNCFOUND''|sed 's/ '"$fncfound"' / /g'`"
else
for fncdep in $FNCDEP ; do
#On vérifie si elle est deja en liste de fabrication
if [ "$fncdep" = "$fncfound" ]; then
INDEP=1
break
fi
if [ -z "$INDEP" ]; then
FNCDEP="`echo ''$FNCDEP''|sed 's/ '"$fncfound"' / /g'`"
FNCDEP="$FNCDEP $fncfound "
fi
done
fi
done
elif [ ! -z "$OUTFUNCTION" ]; then
#on est dans une fonction non nécessaire
echo "outfonction"
else
#On est dans le module de la fonction
index_function module
fi
if [ ! -z "$BINDEX" ]; then
#on est à dans une fonctions nécessaire
FNCEND="`echo ''$FNCTRACE''|awk '{print $1}'|grep "}"`"
if [ ! -z "$FNCEND" ]; then
#on termine la fonction
index_function
else
echo ''$line'' >> "$FNCFILE"
fi
fi
if [ "$FNCTRACE" = "$infunction" ]; then
echo "en fonction"
fi
done < "$fncfile"
} #

inittab() {
dynamicrun
PIDS=$(pidof sh $0) # Process IDs of the various instances of this script.
P_array=( $PIDS ) # Put them in an array (why?).
echo $PIDS # Show process IDs of parent and child processes.
let "instances = ${#P_array[*]} - 1" # Count elements, less 1.
# Why subtract 1?
echo "$instances instance(s) de cette function running."

}

database() {
FINDEX=$(($FINDEX+))
check_pile() {
pile=$1
shift
if [ "$1" = "=>" ]; then
shift
DATA="$*"
TINDEX=$(($INDEX*1))
else
TINDEX=0
fi
}
multiple_check() {
check_target
}
check_target() {
shift;
grow_command;
if [ ! -z `grow_operation` ]; then
grow_operation
fi
}
grow_command() {
COMMAND="$COMMAND $1"
}
term_command() {
if [ "$1" = "-" ]; then
COMMAND="$COMMAND $1"
TERMCOMMAND=1
COMMANDS[${#COMMANDS[@]}]="$COMMAND"
shift
check_pile
else

break
fi
}
check_operation() {
term_command
if [ -z "$TERMCOMMAND" ]; then
case $1 in
"=>")
shift; check_function
;;
"=+")
;;
"=-")
;;
"->")
;;
"<-")
;;
"+-")
;;
"-+")
;;
"+>")
esac
else
DMZCOMMANDS[${#DMZCOMMANDS[@]}]="$COMMAND"
fi
}
grow_operation(){
check_operation

OPERATION="$OPERATION $1"; shift
}
#DATA="$checkfile => Paquets +> Selection <= install -> Extras <+ deinstall =- Exclus <- purge -"
#DATA="pile => positive +> ground <= [GROUND] -> shortcut <+ [SHORTCUT] =- negative <- [NEGATIVE] "
TINDEX=1
if [ -z "$INDEX" ]; then
INDEX=1
fi
set -- $FUNCTIONS
while [ -n "$1" ] ;do
check_pile
done

if [ ! -z "$TINDEX" ]; then
declare -a OPERATION
declare -a COMMANDS
declare -a DMZCOMMANDS

while [ -z "$TERMCOMMAND" ]; do
COMMAND="$pile $1"
positive="$1";
multiple_check;

ground="$1"; grow_command
multiple_check
GROUND="$1"; grow_command
check_target
shortcut="$1"; grow_command
multiple_check
SHORTCUT="$1"; grow_command
check_target
negative="$1"; grow_command
multiple_check
NEGATIVE="$1"; grow_command
check_target
if [ "$1" = "-" ]; then
echo "command terminé"
#command_verify TODO
fi
done

fi

while [ -n "$1" ]; do
for i in $DATA ; do
INDEX="$INDEX $i"
shift
DATA="$DATA $i"
shift
done
done


while read line ; do
echo ''$line''|awk 'print $1' >> $positive
if [ ! -z "`echo $line|awk '{print $2}'|grep "$GROUND"`" ]; then
echo ''$line''|awk 'print $1' >> $ground
elif [ ! -z "`echo $line|awk '{print $2}'|grep "$SHORTCUT"`" ]; then
echo ''$line''|awk 'print $1' >> $shortcut
elif [ ! -z "`echo $line|awk '{print $2}'|grep "$NEGATIVE"`" ]; then
echo ''$line''|awk 'print $1' >> $negative
fi
done < "$pile"

while read line ; do
checkline=$line
while read line ; do
targetline=$line
target="`echo $targetline|awk '{print $1}'`"
check="`echo $checkline|grep "$target"|awk '{print $2}'`"
if [ ! -z "$check" ]; then
set -- $TABLEDATA
for i in $TABLEDATA ; do
PKGFILE=$i
shift

shift
while read line ; do
removed="`echo $removed|sed 's/'" $checkpack "'/ /g'|sed 's/ \ / /g'`"
if [ ! -z "$removed" ]; then
targetfile=$PKGFILE
target="target $1"
echo ''$line' '$1'' > "$targetfile" # gpxe read test
break
else
echo "fais parti de remove"
fi

done < "$sourcedir/$PKGFILE"

done

if [ ! -z "$targetfile" ]; then
echo "Ne fais pas parti de remove"
else
removed="$removedpack $checkpack"
fi
fi
done < "$sourcedir/Paquets"


done < "$sourcedir/$checkfile"

}

init() {
tabledir=cleqc
workdir=servos
}
capter() {
sourcedir=$workdir/$tabledir
checkfile=$sourcedir/dpkg-get-selections

dpkg --get-selections > "$checkfile"
INDEX=0
DATA="$checkfile => Paquets +> Selection <= install -> Extras <+ deinstall =- Exclus <- purge -"
database
}

dynamic_run() {
if [ -z "$ARGV" ]; then
#lancé avec ARGV vide, mais il y a p-e des arguments
ARGV=$*
fi
if [ -z "$*" ] | [ -z "$ARGV" ] ; then
#lancé sans argument
echo "aucun argument disponible, faut choisir une approche "
fi
if [ -n "$ARGV" ] | [ -z "$CLEQCSET"] | [ ! -d "$sourcedir" ]; then
#si ARGV est vide, c'est le premier démarrage et CLEQC est non-défini
mkdir $sourcedir
capter
elif [ -n "$ARGV" ] | [ -z "$CLEQCSET"]; then
#ce n'est pas le premier démarrage, mais cleqc est non-défini
capter
elif [ -n "$ARGV" ]; then
echo "ClEQCSET est a 1"
#cleqcset est a 1
else
set -- $ARGV


while [ -n "$1" ]; do
case "$1" in
-\?|-h|--help)
shift
echo "-d chemin du système modèle; -i installer les paquets immédiatement; -b construire à partir des sources"
exit 0
;;
-d|--directory)
shift
TMPDIR=$1
shift
;;
-b|--build)
BUILD=1
shift
;;
-i|--install)
shift
INSTALL=1
;;
-y|--yes)
shift
if [ -z "$YES" ]; then
YES=N
fi
if [ -z "$PS1" ]|[ ! -z "YES" ]; then
# non-interactive
INTERACTIF=0
else
read -p "Voulez-vous définir des modes interactifs?" -n 1 -i "$YES" INTERACTIF
case $INTERACTIF in
O)
INTERACTIF=1
;;
n)
INTERACTIF=0
;;
esac
YES=O
fi
;;
*)
PACKAGE=$1
shift
;;
esac
done
fi
CFGCLEQC="cleqc.conf"
MSTRAPDIR="$TMPDIR/servos"
MSTRAPCONF="$MSTRAPDIR/mstrap.conf "

if [ -d $MSTRAPDIR ] | [ -z "$CLEQCSET" ]; then
CLEQCSET=1

dynamic_embed
if [ -f $MSTRAPDIR/$CFGCLEQC ] | [ -z "$CLEQCSET" ]; then
. "$MSTRAPDIR/$CFGCLEQC"
fi
cp -p servos.sh $TMPDIR/servos/cleqc.sh
chroot $TMPDIR ./servos/cleqc.sh $*
exit 0
fi

if [ ! -z "$CLEQCSET" ]; then
./servos.sh
exit 0
fi
}

SAVESECTION=""
COMPONENTS=""
SOURCE=""
SUITE=""
KEYRING=""
NEWFULLLIST=""
DECLARE=""
WRITESECT=""
SORTSECT=""
UBUSTRIP=""
DEBSTRIP=""
LIST=""
LIST2=""
DEBIAN=" diffutils iw wpasupplicant scalpel nbd-server clamav-freshclam clamfs clamav-daemon xfce4 xfce4-utils xfce4-settings xfce4-terminal squeeze xfce4-goodies orage wireless-tools xserver-xorg-core libgl1-mesa-dri xserver-xorg-video-nouveau xserver-xorg-video-radeon xserver-xorg-video-vesa xserver-xorg-video-r128 xserver-xorg-video-intel xserver-xorg-video-ati xserver-xorg-video-mga aptitude synaptic wajig dpkg-dev bzip2 python-apt daemon anacron checksecurity debconf-utils libterm-readline-gnu-perl libgnome2-perl libnet-ldap-perl libqtgui4-perl libqtcore4-perl psfontmgr x-ttcidfont-conf diffutils-doc wdiff gpart parted e2fsck-static cdtool setcd mlocate locate mlocate fortunes x11-utils gnupg-doc xloadimage imagemagick eog alsa-utils less gnome-device-manager dhcp3-client ppp bootchart iproute-doc isoquery libasound2-plugins aspell pcmciautils libclamunrar6 cups-common libenchant-voikko fam fuse-utils rng-tools libglide3 gnutls-bin krb5-doc krb5-user libvisual-0.4-plugins gnome-codec-install gstreamer0.10-tools gstreamer0.10-plugins-base gstreamer0.10-plugins-bad gstreamer0.10-plugins-base-apps gstreamer0.10-plugins-cutter gstreamer0.10-plugins-good gstreamer0.10-plugins-ugly librsvg2-common libdata-dump-perl libjasper-runtime librsvg2-bin lm-sensors libcrypt-ssleay-perl libio-socket-ssl-perl nfs-common sox make sysv-rc-conf bum sash ncompress wget lynx util-linux-locales kbd dosfstools wpagui libengine-pkcs11-openssl nickle cairo-5c xfce4-cellmodem-plugin xfce4-linelight-plugin xfce4-messenger-plugin xfce4-mpc-plugin xfce4-radio-plugin xfce4-xfapplet-plugin xfswitch-plugin xfce4-hdaps thunar-thumbnailers gigolo xfmpc xsensors sudo menu xfonts-100dpi xfonts-75dpi xfonts-scalable gpointing-device-settings xz-lzma firmware-linux firmware-linux-free firmware-linux-nonfree "
UBUNTU=" acpid acpi-support acpid adduser adium-theme-ubuntu aircrack-ng alacarte alien alsa-base alsa-utils anacron app-install-data app-install-data-partner apparmor apparmor-utils apport apport-gtk apport-symptoms apt apt-transport-https apt-utils apt-xapian-index aptdaemon apturl apturl-common at at-spi avahi-autoipd avahi-daemon avahi-utils b43-fwcutter baobab base-files base-passwd bash bash-completion bc bcmwl-modaliases bind9-host binfmt-support binutils bluez bluez-alsa bluez-cups bluez-gstreamer bogofilter bogofilter-bdb bogofilter-common branding-ubuntu brasero brasero-cdrkit brasero-common brltty brltty-x11 bsdmainutils bsdutils btrfs-tools build-essential burg burg-common burg-emu burg-pc burg-themes burg-themes-common busybox-initramfs busybox-static byobu bzip2 ca-certificates cabextract cairo-dock cairo-dock-core cairo-dock-data cairo-dock-plug-ins cairo-dock-plug-ins-data cairo-dock-plug-ins-integration capplets-data casper checkbox checkbox-gtk cli-common command-not-found command-not-found-data compiz compiz-core compiz-fusion-plugins-main compiz-gnome compiz-plugins compizconfig-backend-gconf computer-janitor computer-janitor-gtk console-setup console-terminus consolekit coreutils couchdb-bin cpio cpp cpp-4.4 cpu-checker cron cryptsetup cups cups-bsd cups-client cups-common cups-driver-gutenprint cups-ppdc curl dash dbus dbus-x11 dc debconf debconf-i18n debhelper debianutils defoma desktop-file-utils desktopcouch dhcp3-client dhcp3-common dictionaries-common diffutils dmidecode dmraid dmsetup dmz-cursor-theme dnsmasq-base dnsutils doc-base docbook-xml dosfstools dpkg dpkg-dev dvd+rw-tools e2fslibs e2fsprogs ecryptfs-utils ed eject empathy empathy-common eog erlang-base erlang-crypto erlang-inets erlang-mnesia erlang-public-key erlang-runtime-tools erlang-ssl erlang-syntax-tools erlang-xmerl esound-clients esound-common espeak espeak-data ettercap ettercap-common evince evince-common evolution evolution-common evolution-couchdb evolution-data-server evolution-data-server-common evolution-exchange evolution-indicator evolution-plugins evolution-webcal example-content exiv2 fakeroot fancontrol fglrx-modaliases file file-roller findutils firefox firefox-branding firefox-gnome-support fontconfig fontconfig-config foo2zjs foomatic-db-compressed-ppds foomatic-db-engine foomatic-filters freepats friendly-recovery ftp fuse-utils g++ g++-4.4 gamin gbrainy gcalctool gcc gcc-4.4 gcc-4.4-base gcc-4.5-base gconf-defaults-service gconf-editor gconf2 gconf2-common gdb gdm gdm-guest-session gedit gedit-common genisoimage geoip-database gettext gettext-base ghostscript ghostscript-cups ghostscript-x gir1.0-glib-2.0 gksu gnome-about gnome-accessibility-themes gnome-applets gnome-applets-data gnome-bluetooth gnome-codec-install gnome-control-center gnome-desktop-data gnome-dictionary gnome-disk-utility gnome-doc-utils gnome-exe-thumbnailer gnome-icon-theme gnome-keyring gnome-mag gnome-media gnome-media-common gnome-menus gnome-mime-data gnome-nettool gnome-orca gnome-panel gnome-panel-data gnome-power-manager gnome-screensaver gnome-screenshot gnome-search-tool gnome-session gnome-session-bin gnome-session-canberra gnome-session-common gnome-settings-daemon gnome-system-log gnome-system-monitor gnome-system-tools gnome-terminal gnome-terminal-data gnome-themes-selected gnome-themes-ubuntu gnome-user-guide gnome-user-guide-fr gnome-utils gnome-utils-common gnupg gparted gpgv grep groff-base grub-common grub-pc gsfonts gstreamer0.10-alsa gstreamer0.10-ffmpeg gstreamer0.10-gnonlin gstreamer0.10-nice gstreamer0.10-plugins-bad gstreamer0.10-plugins-base gstreamer0.10-plugins-base-apps gstreamer0.10-plugins-good gstreamer0.10-plugins-ugly gstreamer0.10-pulseaudio gstreamer0.10-tools gstreamer0.10-x gtk2-engines gtk2-engines-murrine gtk2-engines-pixbuf gucharmap guile-1.8-libs gvfs gvfs-backends gvfs-fuse gwibber gwibber-service gzip hdparm hicolor-icon-theme hostname hpijs hplip hplip-cups hplip-data html2text humanity-icon-theme hunspell-en-ca hunspell-en-us hunspell-fr hwdata ibus ibus-gtk ibus-pinyin ibus-pinyin-db-android ibus-table icoutils ifupdown im-switch imagemagick indicator-applet indicator-applet-session indicator-application indicator-me indicator-messages indicator-session indicator-sound info initramfs-tools initramfs-tools-bin initscripts inputattach insserv install-info intel-gpu-tools intltool-debian iproute iptables iputils-arping iputils-ping iputils-tracepath irqbalance iso-codes iw jfsutils jockey-common jockey-gtk kbd kerneloops-daemon keyutils kismet klibc-utils language-pack-en language-pack-en-base language-pack-fr language-pack-fr-base language-pack-gnome-en language-pack-gnome-en-base language-pack-gnome-fr language-pack-gnome-fr-base language-selector language-selector-common language-support-en language-support-fr language-support-writing-en language-support-writing-fr laptop-detect launchpad-integration less lftp liba52-0.7.4 libaa1 libacl1 libalgorithm-diff-perl libalgorithm-merge-perl libapparmor-perl libapparmor1 libappindicator0.1-cil libappindicator1 libarchive1 libart-2.0-2 libart2.0-cil libasound2 libasound2-plugins libaspell15 libass4 libatasmart4 libatk1.0-0 libatk1.0-data libatm1 libatspi1.0-0 libattr1 libaudio2 libaudiofile0 libavahi-client3 libavahi-common-data libavahi-common3 libavahi-core7 libavahi-glib1 libavahi-gobject0 libavahi-ui0 libavc1394-0 libavcodec52 libavformat52 libavutil50 libbind9-60 libblkid1 libbluetooth3 libbonobo2-0 libbonobo2-common libbonoboui2-0 libbonoboui2-common libbrasero-media1 libbrlapi0.5 libbsd0 libburn4 libbz2-1.0 libc-ares2 libc-bin libc-dev-bin libc6 libc6-dev libcaca0 libcairo-perl libcairo2 libcairomm-1.0-1 libcamel1.2-14 libcanberra-gtk-module libcanberra-gtk0 libcanberra-pulse libcanberra0 libcap-ng0 libcap2 libcap2-bin libcdaudio1 libcddb2 libcdio-cdda0 libcdio-paranoia0 libcdio10 libcdparanoia0 libcdt4 libcelt0-0 libcheese-gtk18 libck-connector0 libclutter-1.0-0 libclutter-gtk-0.10-0 libcolamd2.7.1 libcomerr2 libcompizconfig0 libcouchdb-glib-1.0-2 libcroco3 libcrypt-passwdmd5-perl libcryptui0 libcups2 libcupscgi1 libcupsdriver1 libcupsimage2 libcupsmime1 libcupsppdc1 libcurl3 libcurl3-gnutls libdaemon0 libdatrie1 libdb4.8 libdbus-1-3 libdbus-glib-1-2 libdbusmenu-glib1 libdbusmenu-gtk1 libdc1394-22 libdca0 libdconf0 libdebconfclient0 libdebian-installer4 libdecoration0 libdesktopcouch-glib-1.0-2 libdevmapper1.02.1 libdigest-sha1-perl libdirac-encoder0 libdirectfb-1.2-9 libdjvulibre-text libdjvulibre21 libdmapsharing2 libdmraid1.0.0.rc16 libdns66 libdotconf1.0 libdpkg-perl libdrm-intel1 libdrm-nouveau1 libdrm-radeon1 libdrm2 libdv4 libdvbpsi6 libdvdcss2 libdvdnav4 libdvdread4 libebackend1.2-0 libebml2 libebook1.2-9 libecal1.2-7 libecryptfs0 libedata-book1.2-2 libedata-cal1.2-7 libedataserver1.2-13 libedataserverui1.2-8 libedit2 libeggdbus-1-0 libegroupwise1.2-13 libelf1 libenca0 libenchant1c2a libept1 libesd0 libespeak1 libetpan13 libevdocument3 libevent-1.4-2 libevolution libevview3 libexempi3 libexif12 libexiv2-6 libexpat1 libfaad2 libffi5 libfftw3-3 libfile-copy-recursive-perl libflac8 libflite1 libfolks-telepathy0 libfolks0 libfont-afm-perl libfontconfig1 libfontenc1 libfreetype6 libfreezethaw-perl libfribidi0 libfs6 libfuse2 libgadu3 libgail-common libgail-gnome-module libgail18 libgamin0 libgc1c2 libgcc1 libgconf2-4 libgconf2.0-cil libgcr0 libgcrypt11 libgd2-xpm libgdata-common libgdata-google1.2-1 libgdata1.2-1 libgdata7 libgdbm3 libgdict-1.0-6 libgdk-pixbuf2.0-0 libgdu-gtk0 libgdu0 libgee2 libgeoip1 libgexiv2-0 libgif4 libgirepository1.0-1 libgksu2-0 libgl1-mesa-dri libgl1-mesa-glx libglade2-0 libglade2.0-cil libgladeui-1-9 libglib-perl libglib2.0-0 libglib2.0-cil libglib2.0-data libglibmm-2.4-1c2a libglu1-mesa libgme0 libgmime-2.4-2 libgmime2.4-cil libgmp3c2 libgnome-bluetooth8 libgnome-desktop-2-17 libgnome-keyring0 libgnome-mag2 libgnome-media0 libgnome-menu2 libgnome-vfs2.0-cil libgnome-window-settings1 libgnome2-0 libgnome2-canvas-perl libgnome2-common libgnome2-perl libgnome2-vfs-perl libgnome2.24-cil libgnomecanvas2-0 libgnomecanvas2-common libgnomekbd-common libgnomekbd4 libgnomepanel2.24-cil libgnomeui-0 libgnomeui-common libgnomevfs2-0 libgnomevfs2-common libgnomevfs2-extra libgnutls26 libgomp1 libgoocanvas-common libgoocanvas3 libgp11-0 libgpg-error0 libgpgme11 libgphoto2-2 libgphoto2-port0 libgpm2 libgpod-common libgpod4 libgraph4 libgraphite3 libgs8 libgsasl7 libgsl0ldbl libgsm1 libgssapi-krb5-2 libgssdp-1.0-2 libgstfarsight0.10-0 libgstreamer-plugins-base0.10-0 libgstreamer0.10-0 libgtk-vnc-1.0-0 libgtk2-perl libgtk2.0-0 libgtk2.0-bin libgtk2.0-cil libgtk2.0-common libgtkglext1 libgtkhtml-editor-common libgtkhtml-editor0 libgtkhtml3.14-19 libgtkmm-2.4-1c2a libgtksourceview2.0-0 libgtksourceview2.0-common libgtkspell0 libgtop2-7 libgtop2-common libgucharmap7 libgudev-1.0-0 libgupnp-1.0-3 libgupnp-igd-1.0-3 libgutenprint2 libgvc5 libgvfscommon0 libgweather-common libgweather1 libgwibber0 libhpmud0 libhtml-format-perl libhtml-parser-perl libhtml-tagset-perl libhtml-tree-perl libhunspell-1.2-0 libhyphen0 libibus2 libical0 libice6 libicu42 libid3tag0 libidl0 libidn11 libido-0.1-0 libiec61883-0 libieee1284-3 libijs-0.35 libilmbase6 libimobiledevice1 libindicate-gtk2 libindicate4 libindicator1 libiptcdata0 libisc60 libisccc60 libisccfg60 libiso9660-7 libisofs6 libiw30 libjack-jackd2-0 libjasper1 libjpeg62 libjs-jquery libjson-glib-1.0-0 libk5crypto3 libkate1 libkeyutils1 libklibc libkpathsea5 libkrb5-3 libkrb5support0 liblaunchpad-integration1 liblaunchpad-integration1.0-cil liblcms1 libldap-2.4-2 liblircclient0 liblocale-gettext-perl liblockfile1 liblouis-data liblouis2 liblqr-1-0 libltdl7 liblua5.1-0 liblwres60 liblzma2 liblzo2-2 libmad0 libmagic1 libmagickcore3 libmagickcore3-extra libmagickwand3 libmail-sendmail-perl libmailtools-perl libmailutils2 libmatroska2 libmeanwhile1 libmetacity-private0 libmimic0 libmission-control-plugins0 libmldbm-perl libmms0 libmng1 libmodplug1 libmono-addins-gui0.2-cil libmono-addins0.2-cil libmono-cairo2.0-cil libmono-corlib2.0-cil libmono-i18n-west2.0-cil libmono-management2.0-cil libmono-posix2.0-cil libmono-security2.0-cil libmono-sharpzip2.84-cil libmono-system2.0-cil libmp3lame0 libmpcdec6 libmpeg2-4 libmpfr4 libmpg123-0 libmtdev1 libmtp8 libmusicbrainz4c2a libmysqlclient16 libnautilus-extension1 libncurses5 libncursesw5 libndesk-dbus-glib1.0-cil libndesk-dbus1.0-cil libneon27-gnutls libnet-dbus-perl libnet1 libnetpbm10 libnewt0.52 libnice0 libnih-dbus1 libnih1 libnl1 libnm-glib2 libnm-util1 libnotify1 libnspr4-0d libnss-mdns libnss3-1d libntfs-3g79 libntfs10 libntlm0 libofa0 libogg0 liboobs-1-5 libopenal1 libopencc1 libopencore-amrnb0 libopencore-amrwb0 libopenexr6 libopenobex1 libopenspc0 liborbit2 liborc-0.4-0 libpam-ck-connector libpam-gnome-keyring libpam-modules libpam-runtime libpam0g libpanel-applet2-0 libpango-perl libpango1.0-0 libpango1.0-common libpangomm-1.4-1 libpaper-utils libpaper1 libparted0debian1 libpathplan4 libpcap0.8 libpci3 libpciaccess0 libpcre3 libpcsclite1 libperl5.10 libpixman-1-0 libplist1 libplymouth2 libpng12-0 libpolkit-agent-1-0 libpolkit-backend-1-0 libpolkit-gobject-1-0 libpolkit-gtk-1-0 libpoppler-glib5 libpoppler7 libpopt0 libportaudio2 libpostproc51 libprotobuf6 libprotoc6 libproxy0 libpst4 libpth20 libpulse-browse0 libpulse-mainloop-glib0 libpulse0 libpurple-bin libpurple0 libpython2.6 libqt3-mt libqt4-core libqt4-dbus libqt4-designer libqt4-gui libqt4-network libqt4-opengl libqt4-script libqt4-sql libqt4-sql-sqlite libqt4-svg libqt4-test libqt4-xml libqtcore4 libqtgui4 libraptor1 librarian0 librasqal2 libraw1394-11 librdf0 libreadline6 librpc-xml-perl librpm1 librpmbuild1 librpmio1 librsvg2-2 librsvg2-common librtmp0 libsamplerate0 libsane libsane-hpaio libsasl2-2 libsasl2-modules libschroedinger-1.0-0 libsctp1 libsdl-image1.2 libsdl1.2debian libsdl1.2debian-pulseaudio libselinux1 libsensors4 libsepol1 libsgutils2-2 libshout3 libsidplay1 libsigc++-2.0-0c2a libsilc-1.1-2 libsilcclient-1.1-3 libslang2 libslp1 libsm6 libsmbclient libsmi2ldbl libsndfile1 libsnmp-base libsnmp15 libsoundtouch1c2 libsoup-gnome2.4-1 libsoup2.4-1 libspectre1 libspeechd2 libspeex1 libspeexdsp1 libsqlite3-0 libss2 libssl0.9.8 libstartup-notification0 libstdc++6 libstdc++6-4.4-dev libstlport4.6ldbl libsvga1 libswscale0 libsyncdaemon-1.0-1 libsys-hostname-long-perl libsysfs2 libt1-5 libtag1-vanilla libtag1c2a libtalloc2 libtar libtasn1-3 libtdb1 libtelepathy-farsight0 libtelepathy-glib0 libtelepathy-logger1 libterm-readkey-perl libtext-charwidth-perl libtext-iconv-perl libtext-wrapi18n-perl libthai-data libthai0 libtheora0 libtie-ixhash-perl libtiff4 libtimedate-perl libtotem-plparser17 libts-0.0-0 libtwolame0 libubuntuone-1.0-1 libudev0 libunique-1.0-0 libunistring0 libunshield0 libupnp3 libupower-glib1 liburi-perl libusb-0.1-4 libusb-1.0-0 libusbmuxd1 libutempter0 libutouch-grail1 libuuid-perl libuuid1 libv4l-0 libva-x11-1 libva1 libvala-0.10-0 libvcdinfo0 libvdpau1 libvisual-0.4-0 libvisual-0.4-plugins libvlc5 libvlccore4 libvorbis0a libvorbisenc2 libvorbisfile3 libvpx0 libvte-common libvte9 libwavpack1 libwbclient0 libwebkit-1.0-2 libwebkit-1.0-common libwildmidi0 libwmf0.2-7 libwmf0.2-7-gtk libwnck-common libwnck22 libwpd8c2a libwpg-0.1-1 libwps-0.1-1 libwrap0 libwww-perl libx11-6 libx11-data libx11-xcb1 libx264-98 libx86-1 libxapian15 libxau6 libxaw7 libxcb-atom1 libxcb-aux0 libxcb-dri2-0 libxcb-event1 libxcb-keysyms1 libxcb-randr0 libxcb-render0 libxcb-shm0 libxcb-xv0 libxcb1 libxcomposite1 libxcursor1 libxdamage1 libxdmcp6 libxdot4 libxext6 libxfixes3 libxfont1 libxft2 libxi6 libxinerama1 libxkbfile1 libxklavier16 libxml-parser-perl libxml-twig-perl libxml-xpath-perl libxml2 libxml2-utils libxmu6 libxmuu1 libxp6 libxpm4 libxrandr2 libxrender1 libxres1 libxslt1.1 libxss1 libxt6 libxtst6 libxv1 libxvidcore4 libxvmc1 libxxf86dga1 libxxf86vm1 libzbar0 libzephyr4 light-themes linux-firmware linux-image-2.6.35-22-generic linux-image-2.6.35-24-generic linux-libc-dev linux-sound-base lksctp-tools lm-sensors localechooser-data locales lockfile-progs login logrotate lp-solve lsb lsb-base lsb-core lsb-cxx lsb-desktop lsb-graphics lsb-languages lsb-multimedia lsb-printing lsb-release lshw lsof ltrace lupin-casper lzma m4 mailutils make makedev man-db manpages manpages-dev manpages-fr mawk media-player-info memtest86+ metacity metacity-common mime-support min12xxw mlocate mobile-broadband-provider-info modemmanager module-init-tools mono-2.0-gac mono-csharp-shell mono-gac mono-gmcs mono-runtime mount mountall mousetweaks mozilla-plugin-vlc mplayer mscompress mtools mtr-tiny myspell-en-au myspell-en-gb myspell-en-za mysql-common nano nautilus nautilus-data nautilus-sendto nautilus-sendto-empathy nautilus-share ncurses-base ncurses-bin ncurses-term ndiswrapper-common ndiswrapper-utils-1.9 net-tools netbase netcat-openbsd netpbm network-manager network-manager-gnome network-manager-pptp network-manager-pptp-gnome nmap notify-osd notify-osd-icons ntfs-3g ntfsprogs ntpdate nvidia-185-modaliases nvidia-180-modaliases nvidia-173-modaliases nvidia-96-modaliases nvidia-common nvidia-current-modaliases obex-data-server obexd-client onboard openoffice.org-base-core openoffice.org-calc openoffice.org-common openoffice.org-core openoffice.org-draw openoffice.org-emailmerge openoffice.org-gnome openoffice.org-gtk openoffice.org-help-fr openoffice.org-hyphenation-fr openoffice.org-impress openoffice.org-l10n-common openoffice.org-l10n-fr openoffice.org-math openoffice.org-style-human openoffice.org-thesaurus-fr openoffice.org-writer openprinting-ppds openssh-client openssl os-prober parted passwd patch pax pciutils pcmciautils perl perl-base perl-modules pitivi pkg-config plymouth plymouth-label plymouth-theme-ubuntu-logo plymouth-theme-ubuntu-text pm-utils pnm2ppa po-debconf policykit-1 policykit-1-gnome policykit-desktop-privileges poppler-utils popularity-contest postfix powermgmt-base ppp pppconfig pppoeconf pptp-linux pptview procps protobuf-compiler psmisc pulseaudio pulseaudio-esound-compat pulseaudio-module-bluetooth pulseaudio-module-gconf pulseaudio-module-x11 pulseaudio-utils pxljr python python-appindicator python-apport python-apt python-aptdaemon python-aptdaemon-gtk python-argparse python-avahi python-brlapi python-cairo python-central python-configglue python-couchdb python-crypto python-cups python-cupshelpers python-dbus python-debian python-desktopcouch-records python-egenix-mxdatetime python-egenix-mxtools python-farsight python-gconf python-gdbm python-glade2 python-gmenu python-gnome2 python-gnomeapplet python-gnomecanvas python-gnomekeyring python-gnupginterface python-gobject python-gobject-cairo python-gst0.10 python-gtk2 python-gtksourceview2 python-gtkspell python-httplib2 python-ibus python-imaging python-indicate python-launchpad-integration python-launchpadlib python-lazr.restfulclient python-lazr.uri python-libproxy python-libxml2 python-louis python-mako python-markupsafe python-minimal python-newt python-notify python-oauth python-openssl python-pam python-papyon python-pexpect python-pkg-resources python-problem-report python-protobuf python-pyatspi python-pycurl python-pygoocanvas python-pyicu python-pyinotify python-pyorbit python-rdflib python-serial python-simplejson python-smbc python-software-properties python-speechd python-support python-telepathy python-twisted-bin python-twisted-core python-twisted-names python-twisted-web python-ubuntuone python-ubuntuone-client python-ubuntuone-storageprotocol python-uno python-virtkey python-vte python-wadllib python-webkit python-wnck python-xapian python-xdg python-xkit python-zope.interface python2.6 python2.6-minimal radeontool rarian-compat rdate rdesktop readline-common realplay reiserfsprogs rhythmbox rhythmbox-plugin-cdrecorder rhythmbox-plugins rhythmbox-ubuntuone-music-store rpm rpm-common rpm2cpio rsync rsyslog rtkit samba-common samba-common-bin sane-utils screen screen-resolution-extra screensaver-default-images seahorse sed sensible-utils sessioninstaller sgml-base sgml-data shared-mime-info shotwell simple-scan simplecommeubuntu skype smbclient software-center software-properties-gtk speech-dispatcher splix ssh-askpass-gnome ssl-cert strace sudo synaptic syslinux syslinux-common system-config-printer-common system-config-printer-gnome system-config-printer-udev system-tools-backends sysv-rc sysvinit-utils tar tcl tcl8.4 tcpd tcpdump telepathy-butterfly telepathy-gabble telepathy-haze telepathy-idle telepathy-logger telepathy-mission-control-5 telepathy-salut telnet time tomboy toshset totem totem-common totem-mozilla totem-plugins traceroute transmission-common transmission-gtk tsclient tsconf ttf-dejavu-core ttf-droid ttf-freefont ttf-indic-fonts-core ttf-kacst-one ttf-khmeros-core ttf-lao ttf-liberation ttf-opensymbol ttf-punjabi-fonts ttf-symbol-replacement-wine1.3 ttf-takao-pgothic ttf-thai-tlwg ttf-ubuntu-font-family ttf-unfonts-core ttf-wqy-microhei tzdata ubiquity ubiquity-casper ubiquity-frontend-gtk ubiquity-slideshow-ubuntu ubiquity-ubuntu-artwork ubufox ubuntu-artwork ubuntu-desktop ubuntu-docs ubuntu-extras-keyring ubuntu-keyring ubuntu-minimal ubuntu-mono ubuntu-sounds ubuntu-sso-client ubuntu-standard ubuntu-system-service ubuntu-wallpapers ubuntuone-client ubuntuone-client-gnome ucf udev udisks ufw unattended-upgrades uno-libs3 unrar-free unshield unzip update-inetd update-manager update-manager-core update-notifier update-notifier-common upower upstart ure ureadahead usb-creator-common usb-creator-gtk usb-modeswitch usb-modeswitch-data usbmuxd usbutils user-setup util-linux uuid-runtime v86d vbetool vim-common vim-tiny vinagre vino vlc vlc-data vlc-nox vlc-plugin-notify vlc-plugin-pulse w3m wamerican wbritish wfrench wget whiptail whois winbind wine1.3 wine1.3-gecko winetricks wireless-crda wireless-tools wireshark wireshark-common wisotool wodim wpasupplicant x-ttcidfont-conf x11-apps x11-common x11-session-utils x11-utils x11-xfs-utils x11-xkb-utils x11-xserver-utils xauth xbitmaps xcursor-themes xdg-user-dirs xdg-user-dirs-gtk xdg-utils xfonts-100dpi xfonts-75dpi xfonts-base xfonts-encodings xfonts-mathml xfonts-scalable xfonts-utils xfsprogs xinit xinput xkb-data xml-core xorg xorg-docs-core xscreensaver-data xscreensaver-gl xserver-common xserver-xorg xserver-xorg-core xserver-xorg-input-all xserver-xorg-input-evdev xserver-xorg-input-mouse xserver-xorg-input-synaptics xserver-xorg-input-vmmouse xserver-xorg-input-wacom xserver-xorg-video-all xserver-xorg-video-apm xserver-xorg-video-ark xserver-xorg-video-ati xserver-xorg-video-chips xserver-xorg-video-cirrus xserver-xorg-video-fbdev xserver-xorg-video-geode xserver-xorg-video-i128 xserver-xorg-video-i740 xserver-xorg-video-intel xserver-xorg-video-mach64 xserver-xorg-video-mga xserver-xorg-video-neomagic xserver-xorg-video-nouveau xserver-xorg-video-nv xserver-xorg-video-openchrome xserver-xorg-video-r128 xserver-xorg-video-radeon xserver-xorg-video-rendition xserver-xorg-video-s3 xserver-xorg-video-s3virge xserver-xorg-video-savage xserver-xorg-video-siliconmotion xserver-xorg-video-sis xserver-xorg-video-sisusb xserver-xorg-video-tdfx xserver-xorg-video-trident xserver-xorg-video-tseng xserver-xorg-video-vesa xserver-xorg-video-vmware xserver-xorg-video-voodoo xsltproc xterm xul-ext-ubufox xulrunner-1.9.2 xz-utils yelp zenity zip zlib1g "
#exclude from UBUNTU -> prefer debian
MSTRAPDIR=multistrap.conf.d
MSTRAPCONF=$MSTRAPDIR/cleqc-mstrap.conf
MSTRAPSOURCE=$MSTRAPDIR/source-mstrap.conf
MSTRAPPRIORITY=$MSTRAPDIR/source-priority.conf
MSTRAPDICT=$MSTRAPDIR/dictionnaire.conf
TMPDIR=$MSTRAPDIR/tmp
rm -R $TMPDIR
mkdir $TMPDIR

remove_priorities() {
if [ -f "$MSTRAPPRIORITY" ]; then
PS3='Détruire le fichier de priorité ?'
select NEWINSTALL in Oui Non
do
if [ "$NEWINSTALL" = "Oui" ]; then
cp $MSTRAPPRIORITY $MSTRAPPRIORITY.save
rm $MSTRAPPRIORITY
break
elif [ "$NEWINSTALL" = "Non" ]; then
break
else
print 'Choix invalide'
fi
done
fi
}

remove_source() {

if [ -f "$MSTRAPSOURCE" ]; then
PS3='Détruire le fichier de sources ?'
select NEWINSTALL in Oui Non
do
if [ "$NEWINSTALL" = "Oui" ]; then
cp $MSTRAPSOURCE $MSTRAPSOURCE.save
rm $MSTRAPSOURCE
break
elif [ "$NEWINSTALL" = "Non" ]; then
break
else
print 'Choix invalide'
fi
done
fi
}

remove_dictionnaire() {
if [ -f "$MSTRAPDICT" ]; then
PS3='Détruire le dictionnaire ?'
select NEWINSTALL in Oui Non
do
if [ "$NEWINSTALL" = "Oui" ]; then
cp $MSTRAPDICT $MSTRAPDICT.save
rm $MSTRAPDICT
break
elif [ "$NEWINSTALL" = "Non" ]; then
break
else
print 'Choix invalide'
fi
done
fi
}

dynamic_embed() {

if [ ! -z "$NEWSOURCE" ]; then

EMBEDDED=""
while read -r line ; do
embedded=$line
if [ ! -z "`echo ''$embedded''|grep "declare -a TAXO_"|grep -v "|grep"|grep -v ">"|grep -v "|sed"`" ]; then
echo ''$embedded''
if [ -z "$EMBEDDED" ]; then
echo "Déclaration taxonomique trouvée"
cat $MSTRAPSOURCE >> "$TMPDIR/cleqc.sh"
EMBEDDED=1
fi
elif [ ! -z "`echo ''$embedded''|grep "declare -a TAXO"|grep -v "|grep"|grep -v ">"|grep -v "|sed"`" ]; then
if [ ! -z "$EMBEDDED" ]; then
cat $TMPDIR/priority >> "$TMPDIR/cleqc.sh"
echo "Déclaration du dictionnaire trouvée"
EMBEDDED=0
fi

else
echo -e ''$line'' >> "$TMPDIR/cleqc.sh"
fi
done < "cleqc.sh"

if [ -f servos.sh ]; then
cp servos.sh savedservos.sh
rm servos.sh

fi
echo "Création du code dynamique"
cat $TMPDIR/cleqc.sh > servos.sh
chmod +x servos.sh

####|sed 's/#bslash/\//g'|sed 's/#dquote/'"\""'/g'|sed 's/#grave/\`/g'|sed 's/#squote/\'/g'|sed 's/#slash/\/g'

fi

}

readsource() {
readstr="`echo ''$embedded''|sed 's/declare -a TAXO_//'|sed 's/(//'|sed 's/)//'`"
read -e -p "Effacez ou conservez: " -i "$readstr" readstr < /dev/tty
embedded='declare -a TAXO_'`echo ''"$readstr"''|sed 's/=/=(/'`' )'
}


embedded_source() {

while read line ; do
NEWSOURCE=1
NEWPRIORITY=1
NEWDICT=1
embedded=$line
embstr="`echo ''$embedded''|awk '{print $3}'| sed 's/(//'`"

if [ ! -z "`echo ''$embedded''|grep "declare -a TAXO_"|grep -v "|grep"|grep -v ">"|grep -v "|sed"`" ]; then

readsource

if [ ! -z "$embedded" ]; then
embed_source
fi

if [ ! -z "$embedded" ]; then
echo ''$embedded'' >> "$MSTRAPSOURCE"

fi

elif [ ! -z "`echo ''$embedded''|grep "declare -a TAXO"|grep -v "|grep"|grep -v ">"|grep -v "|sed"`" ]; then

embedded="`echo ''$embedded'' |sed 's/declare -a TAXO=( //'|sed 's/ )//'`"
embed_priority

elif [ ! -z "`echo ''$embedded''|grep "TAXODICT="|grep -v "|grep"|grep -v "|sed"|grep -v ">"|grep -v "|sed"`" ]; then
embedded="`echo ''$embedded'' |sed 's/\`//g'|sed 's/\"//g'|sed 's/TAXODICT= //'|sed 's/echo//g'`"

embed_dict

fi



done < "cleqc.sh"


}

embed_source() {
if [ -f "$MSTRAPSOURCE" ]; then
while read line ; do
linestr="`echo ''$line''|awk '{print $3}'| sed 's/(//'`"
if [ ! -z "`echo ''$embstr''|grep "$linestr"`" ]; then
echo "La source est connu"
NEWSOURCE=0
embedded=""
break
fi
done < "$MSTRAPSOURCE"
else
echo "La source est inconnu"
NEWSOURCE=0
fi
}

embed_priority() {
if [ -f "$MSTRAPPRIORITY" ]; then
while read line ; do
#line=`echo "$line"|sed 's/\//#bslash/g'|sed 's/'\"'/#dquote/g'|sed 's/\`/#grave/g'|sed 's/\'/#squote/g'|sed 's/\/#slash/g'|sed 's/\(/#oppar/g'|sed 's/\)/#clpar/g'`
#line=`echo "$line"`
if [ ! -z "`echo ''$embedded''|grep "$line"`" ]; then
echo "La priorité est connu"
NEWPRIORITY=0
break
fi
done < "$MSTRAPPRIORITY"
else
echo "La priorité est inconnu"
NEWPRIORITY=1
fi
if [ ! -z "$NEWPRIORITY" ]; then
for i in $embedded ; do
echo ''$i'' >> "$MSTRAPPRIORITY"
NEWPRIORITY=0
done
fi
}

embed_dict() {
if [ -f "$MSTRAPDICT" ]; then
while read line ; do
if [ ! -z "`echo ''$embedded''|grep "$line"`" ]; then
echo "Le dictionnaire est connu"
echo ''$line''
NEWDICT=0
break
fi
done < "$MSTRAPDICT"
else
echo "Le dictionnaire est inconnu"
echo ''$embedded''
NEWDICT=1
fi

if [ ! -z "$NEWDICT" ]; then
for i in $embedded ; do
echo ''$i'' >> "$MSTRAPDICT"
NEWDICT=0
done

fi
}


instruct_search() {
if [ -f "$MSTRAPSOURCE" ]; then
. "$MSTRAPSOURCE"
else
declare -a TAXO_debian=( ftp.debian.org debian-keyring Debian 0 )
declare -a TAXO_cleqc=( cleqc.bandoing.com Bandoing )
declare -a TAXO_canonical=( archive.canonical.com ubuntu-keyring Canonical )
declare -a TAXO_fullubuntu=( archive.ubuntu.com/ubuntu ubuntu-keyring Ubuntu ubu language )
declare -a TAXO_extraubuntu=( extras.ubuntu.com ubuntu-extras-keyring Ubuntu-Extra )
declare -a TAXO_securubuntu=( maverick-security ubuntu-keyring Ubuntu-Security )
declare -a TAXO_updateubuntu=( maverick-updates ubuntu-keyring Ubuntu-Updates )
declare -a TAXO_proposedubuntu=( maverick-proposed ubuntu-keyring Ubuntu-Proposed )
declare -a TAXO_backportsubuntu=( maverick-backports ubuntu-keyring Backports-Proposed )
declare -a TAXO_bean123=( bean123 no-keyring Burg burg )
declare -a TAXO_pmcenery=( pmcenery no-keyring IPod libgpod imobiledevice galinette dvb-apps slimrat usbmux gpod xmltv ifuse ipheth-utils nftytool )
declare -a TAXO_slagui=( s-lagui no-keyring UbuKey gmediafinder gstyle ubukey ushare-gui xcur2png python-beautifulsoup screencastor )
declare -a TAXO_uck=( uck-team no-keyring Uck uck )
declare -a TAXO_wine=( wine no-keyring Wine wine ttf-symbol-replacement winetricks wisotools )
declare -a TAXO_xbmc=( xbmc Xbmc xbmc-ppa-keyring xbmc libnfo1 )

fi
if [ -f "$MSTRAPPRIORITY" ]; then
echo -n 'declare -a TAXO=( ' > "$TMPDIR/priority"
while read line ;do
echo -n ''$line '' >> "$TMPDIR/priority"
done < "$MSTRAPPRIORITY"
echo -n ')' >> "$TMPDIR/priority"
. "$TMPDIR/priority"
else

declare -a TAXO=( ${TAXO_cleqc[0]} ${TAXO_debian[0]} ${TAXO_canonical[0]} ${TAXO_xbmc[0]} ${TAXO_bean123[0]} ${TAXO_pmcenery[0]} ${TAXO_slagui[0]} ${TAXO_uck[0]} ${TAXO_wine[0]} ${TAXO_extraubuntu[0]} ${TAXO_securubuntu[0]} ${TAXO_updateubuntu[0]} ${TAXO_proposedubuntu[0]} ${TAXO_backportsubuntu[0]} ${TAXO_fullubuntu[0]} ${TAXO_cleqc[0]} ${TAXO_debian[0]} ${TAXO_canonical[0]} ${TAXO_xbmc[0]} ${TAXO_bean123[0]} ${TAXO_pmcenery[0]} ${TAXO_slagui[0]} ${TAXO_uck[0]} ${TAXO_wine[0]} ${TAXO_extraubuntu[0]} ${TAXO_securubuntu[0]} ${TAXO_updateubuntu[0]} ${TAXO_proposedubuntu[0]} ${TAXO_backportsubuntu[0]} ${TAXO_fullubuntu[0]} )fi

if [ -f "$MSTRAPDICT" ]; then
echo -n 'TAXODICT=" ' > "$TMPDIR/taxodict"
while read line ;do
echo -n '`echo '$line'` ' >> "$TMPDIR/taxodict"
done < "$MSTRAPDICT"
echo -n '"' >> "$TMPDIR/taxodict"
. "$TMPDIR/taxodict"
else

TAXODICT=" `echo ${TAXO_cleqc[@]:3}` `echo ${TAXO_debian[@]:3}` `echo ${TAXO_canonical[@]:3}` `echo ${TAXO_bean123[@]:3}` `echo ${TAXO_pmcenery[@]:3}` `echo ${TAXO_slagui[@]:3}` `echo ${TAXO_uck[@]:3}` `echo ${TAXO_wine[@]:3}` `echo ${TAXO_fullubuntu[@]:3}` `echo ${TAXO_extraubuntu[@]:3}` `echo ${TAXO_securubuntu[@]:3}` `echo ${TAXO_updateubuntu[@]:3}` `echo ${TAXO_proposedubuntu[@]:3}` `echo ${TAXO_backportsubuntu[@]:3}` "
fi

TAXODICT=" `echo ''$TAXODICT''|sed 's/ 0 / /g'` "

FOUND=0
for i in `echo ''${TAXO[@]}''` ; do
if [ ! -z "`echo ''$SEARCH''|grep "$i"`" ]; then
SEARCH=$i
FOUND=1
break
fi
done
if [ ! -z "$FOUND" ]; then


if [ -f "$MSTRAPPRIORITY" ]; then

if [ -f "$TMPDIR/menusource" ]; then
echo '# Changer et sauvegarder sous menu.conf pour activer' > savedmenu.conf
cat $TMPDIR/menusource >> savedmenu.conf
cat $TMPDIR/menusource > $TMPDIR/savedmenu
fi

index=0
echo 'case $SEARCH in' > "$TMPDIR/menusource"
while read line ; do
line="`echo ''$line''|sed 's/${TAXO_/\`echo ${TAXO_/'|sed 's/[0]}/[@]:3}\`/'`"
echo -n '${TAXO['$index']}' >> "$TMPDIR/menusource"
index=$(($index+1))
echo " )" >> "$TMPDIR/menusource"
echo 'FULLTAXO=" '$line' "' >> "$TMPDIR/menusource"
line="`echo ''$line''|sed 's/\`echo //'|sed 's/[@]:3}\`/[1]}/'`"
echo 'TAG=" '$line'` "' >> "$TMPDIR/menusource"
line="`echo ''$line''|sed 's/[1]}/[2]}/'`"
echo 'if [ ! "'$line'" = "no-keyring" ]; then' >> "$TMPDIR/menusource"
echo 'KEYRING="'$line'"' >> "$TMPDIR/menusource"
echo 'fi' >> "$TMPDIR/menusource"
echo ";;" >> "$TMPDIR/menusource"
done < "$MSTRAPPRIORITY"
echo 'esac' >> "$TMPDIR/menusource"
. "$TMPDIR/menusource"
else

if [ -f menu.conf ]; then
user_menu_fallback
else
deleted_menu_fallback
fi


fi

else

read -e -p "La source n'existe pas, voulez-vous la créer [O/n]:" -i "O" -c 2 CREATESOURCE
read -e -p "Nom de la source:" -i "$SEARCH" -d " " SOURCENAME

case $CREATESOURCE in
[O,o]*)
URL=`echo ''$SEARCH''|sed 's/SOURCE=//g'|awk '{print $1}'`
read -e -p "URL ou PATTERN:" -i "$URL" -d " " SOURCEURL
read -e -p "Keyring [vide=no-keyring]:" -i "debian-keyring" -d " " SOURCEKEYRING

echo -n 'declare -a TAXO_'$SOURCENAME'=( '$SOURCEURL' '$SOURCENAME' '$SOURCEKEYRING' ' >> "$MSTRAPSOURCE"

while [ ! -z "$PATTERN" ]; do
read -e -p "pattern [vide=arrêt]:" -i "" -d " " PATTERN
echo -n ''$PATTERN '' >> "$MSTRAPSOURCE"

done
echo ')' >> "$MSTRAPSOURCE"

echo '${TAXO_'$SOURCENAME'[0]}' >> "$MSTRAPPRIORITY"

nano "MSTRAPPRIORITY"

embedded_source
#instruct_search

;;
[n,N]*)
;;
esac
fi

if [ ! -z "$FOUND" ]; then
taxonomie
fi

}

user_menu_fallback() {

. "$MSTRAPDIR/menu.conf"

}

deleted_menu_fallback() {

case $SEARCH in

${TAXO[0]} )
FULLTAXO=" `echo ${TAXO_cleqc[@]:3}` "
TAG="${TAXO_cleqc[1]}"
KEYRING="${TAXO_cleqc[2]}"
;;
${TAXO[1]} )
FULLTAXO=" `echo ${TAXO_debian[@]:3}` "
TAG="${TAXO_debian[1]}"
;;
${TAXO[2]} )
FULLTAXO=" `echo ${TAXO_canonical[@]:3}` "
TAG="${TAXO_canonical[1]}"
;;
${TAXO[3]} )
FULLTAXO=" `echo ${TAXO_xbmc[@]:3}` "
TAG="${TAXO_xbmc[1]}"
;;
${TAXO[4]} )
FULLTAXO=" `echo ${TAXO_bean123[@]:3}` "
TAG="${TAXO_bean123[1]}"
;;
${TAXO[5]} )
FULLTAXO=" `echo ${TAXO_pmcenery[@]:3}` "
TAG="${TAXO_pmcenery[1]}"
;;
${TAXO[6]} )
FULLTAXO=" `echo ${TAXO_slagui[@]:3}` "
TAG="${TAXO_slagui[1]}"
;;
${TAXO[7]} )
FULLTAXO=" `echo ${TAXO_uck[@]:3}` "
TAG="${TAXO_uck[1]}"
;;
${TAXO[8]} )
FULLTAXO=" `echo ${TAXO_wine[@]:3}` "
TAG="${TAXO_wine[1]}"
;;
${TAXO[9]} )
FULLTAXO=" `echo ${TAXO_extraubuntu[@]:3}` "
TAG="${TAXO_extraubuntu[1]}"
;;
${TAXO[10]} )
FULLTAXO=" `echo ${TAXO_securubuntu[@]:3}` "
TAG="${TAXO_securubuntu[1]}"
;;
${TAXO[11]} )
FULLTAXO=" `echo ${TAXO_updateubuntu[@]:3}` "
TAG="${TAXO_updateubuntu[1]}"
;;
${TAXO[12]} )
FULLTAXO=" `echo ${TAXO_proposedubuntu[@]:3}` "
TAG="${TAXO_proposedeubuntu[1]}"
;;
${TAXO[13]} )
FULLTAXO=" `echo ${TAXO_backportsubuntu[@]:3}` "
TAG="${TAXO_backportsubuntu[1]}"
;;
${TAXO[14]} )
FULLTAXO=" `echo ${TAXO_fullubuntu[@]:3}` "
TAG="${TAXO_fullubuntu[1]}"
;;
esac

}

sources_list() {

FULLLIST="$DEBIAN $UBUNTU"
#LIST=$FULLLIST
#cleanlist

cat /etc/apt/sources.list /etc/apt/sources.list.d/*.list|grep -v "#"|sed 's/deb /SOURCE=/' > sources.list
declare -a SOURCEDATA=""
while read line ; do
if [ ! -z "`echo ''$line''|sed 's/ //g'`" ]; then
DEFAULTLIST=""

SOURCEDATA[${#SOURCEDATA[@]}]="$line"

KEYRING=debian-archive-keyring
SUITE=`echo ''$line''|awk '{ print $2 }'`
COMPONENTS=`echo ''$line''|awk '{ print ($3,$4,$5,$6,$7,$8) }'`
SEARCH=`echo ''$line''|sed 's/SOURCE=//'|awk '{ print $0 }'`

SOURCE=`echo ''$line''|sed 's/SOURCE=//'|awk '{ print $1 }'`

instruct_search

sortcontent

fi
done < "sources.list"




}

verify_list() {

if [ ! "$LIST" = "$SECTION" ]; then
list_by_section
FULLLIST=$NEWLIST
fi
}

taxonomie() {
LIST2=""
NEWFULLLIST=""
NEWFULLTAXO=""
STRIPLIST=""
SAVESECTION="`echo '' $SAVESECTION ''|sed 's/'" $TAG "'/ /g'|sed 's/ \ / /g'`"
SAVESECTION="$SAVESECTION $TAG "
if [ ! -z "`echo ''$FULLTAXO''|sed 's/ //g'`" ]; then
for a in $FULLTAXO; do
if [ ! -z "`echo ''$FULLLIST''|sed 's/0//g'|grep "$a"`" ]; then
NEWFULLTAXO="$NEWFULLTAXO $a"
FULLTAXO="`echo ''$FULLTAXO''|sed 's/'" $a "'/ /g'`"
fi
done
fi
if [ ! -z "`echo ''$NEWFULLTAXO''|sed 's/ //g'`" ]; then
for b in $FULLLIST ; do
FINDPKG=""
for c in $NEWFULLTAXO ; do
if [ ! -z "`echo ''$b''|grep "$c"`" ]; then
FINDPKG=1
echo "$b est dans la taxonomie de $c"
FULLLIST="`echo '' $FULLLIST ''|sed 's/'" $b "'/ /g'|sed 's/ \ / /g'`"
break
fi
done


if [ ! -z "$FINDPKG" ]; then
STRIPLIST="$STRIPLIST $b "
else
NEWFULLLIST="$NEWFULLLIST $b "
fi

done

LIST=$STRIPLIST
cleanlist

fi


createsect

if [ "`echo ''$FULLTAXO''|sed 's/ //g'`" = "0" ]; then
FULLTAXO=$TAXODICT
DEFAULTLIST=1
taxonomie
FULLLIST=$SECTIONLIST
else
DEFAULTLIST=""
SECTION=$LIST
WRITESECT=1
list_by_section
FULLLIST=$NEWLIST
fi
}

cleanlist() {
DOUBLON=""
NEWLIST2=""
NEWLIST=""
ONELIST=""
if [ -z "`echo ''$LIST2''|sed 's/ //g'`" ]; then
LIST2=$LIST
ONELIST=1
fi
for k in $LIST2; do
if [ ! -z "`echo ''$LIST''|grep " $k "`" ]; then
NEWLIST2="$NEWLIST2 $k "
LIST2="`echo ''$LIST2''|sed 's/'" $k "'/ /g'`"
else
NEWLIST="$NEWLIST $k "
fi
done
if [ ! -z "$ONELIST" ]; then
LIST="$NEWLIST2 $LIST2 "
else
LIST="$NEWLIST $NEWLIST2 "
fi
#removed_from_clean_list_FUNCTION


}

removed_from_clean_list_FUNCTION() {
for l in $LIST ; do
INCR=0

if [ -z "$ONELIST" ]; then
for m in $NEWLIST2 ; do
if [ "$l" = "$m" ]; then
INCR=$(($INCR + 1))
if [ "$INCR" -eq "2" ]; then
echo "$l est doublon"
break
fi
fi
done
fi

if [ -z "$ONELIST" ]; then
NEWLIST2="`echo ''$NEWLIST2''|sed 's/'" $m "'/ /g'`"
fi

if [ "$INCR" -eq 1 ]; then
DOUBLON="$DOUBLON $l"

else
NEWLIST="$NEWLIST $l"
fi
done
LIST=$NEWLIST
}

removesect() {
for s in $SAVESECTION ; do
if [ -f "$TMPDIR/$s" ]; then
rm $TMPDIR/$s
SAVESECTION="`echo '' $SAVESECTION ''|sed 's/'" $TAG "'/ /g'|sed 's/ \ / /g'`"
fi
done
}

list_by_section() {

SECTIONLIST=""
NEWLIST=""
NEWSECTION=""

if [ ! "$SECTION" = "$LIST" ]; then
for x in $SECTION; do
if [ ! -z "`echo '' $LIST ''|grep " $x "|sed 's/ //g'`" ]; then
NEWSECTION="$NEWSECTION $x "
SECTION="`echo '' $SECTION ''|sed 's/'" $x "'/ /g'|sed 's/ \ / /g'`"
fi
done
echo "Aucun paquets correspondant pour: $SECTION"
else
NEWSECTION=$SECTION
fi

for y in $LIST ; do
DEPLACE=""
if [ ! -z "`echo ''$NEWSECTION''|sed 's/ //g'`" ]; then
for z in $NEWSECTION; do
if [ ! -z "`echo '' $y ''|grep " $z "|sed 's/ //g'`" ]; then
DEPLACE=1
echo "$y est dans la section $z"
break
fi
done
else
if [ ! -z "$DEFAULTLIST" ]; then
DEPLACE=1
fi
fi
if [ ! -z "$DEPLACE" ]; then
SECTIONLIST="$SECTIONLIST $y"
if [ ! -z "$WRITESECT" ]; then
echo ''$y'' >> $TMPDIR/$TAG
fi
if [ -z "`echo '' $LIST ''|grep " $z "|sed 's/ //g'`" ] || [ ! -z "`echo $NEWSECTION|sed 's/ //g'`" ]; then
NEWSECTION="`echo '' $NEWSECTION ''|sed 's/'" $z "'/ /g'|sed 's/ \ / /g'`"
fi
else
NEWLIST="$NEWLIST $y "
fi
done

}

mstrap_conf() {
if [ ! -z "$TAG" ]; then
echo '['$TAG']' >> $MSTRAPCONF
if [ ! -z "`echo ''$PKGLIST''|sed 's/ //g'`" ]; then
echo 'packages='$PKGLIST'' >> $MSTRAPCONF
PKGLIST=""
fi
if [ ! -z "`echo ''$SOURCE''|sed 's/ //g'`" ]; then
echo 'source='$SOURCE'' >> $MSTRAPCONF
SOURCE=""
fi
if [ ! -z "`echo ''$KEYRING''|sed 's/ //g'`" ]; then
echo 'keyring='$KEYRING'' >> $MSTRAPCONF
KEYRING=""
fi
if [ ! -z "`echo ''$SUITE''|sed 's/ //g'`" ]; then
echo 'suite='$SUITE'' >> $MSTRAPCONF
SUITE=""
fi
if [ ! -z "`echo ''$COMPONENTS''|sed 's/ //g'`" ]; then
echo 'components='$COMPONENTS'' >> $MSTRAPCONF
COMPONENTS=""
fi
echo '' >> $MSTRAPCONF
else
echo "Liste vide"
fi
}

createsect() {
for i in $SAVESECTION ; do
if [ ! -f $TMPDIR/$i ]; then
touch $TMPDIR/$i
fi
done
}

sortcontent() {
for i in $SAVESECTION ; do
SORTSECT=""

for j in `cat $TMPDIR/$i` ; do
SORTSECT="$SORTSECT $j"

done
LIST=$SORTSECT
cleanlist
TAG=$i
PKGLIST=$LIST

mstrap_conf
done
removesect
}

cmplist() {
echo ""
for i in $UBUNTU ; do
echo -n "$i"
CONFLIT=""
if [ -z "`for z in $SECTION ; do echo $i|grep $z ; done`" ]; then
for j in $DEBIAN ; do
if [ "$i" = "$j" ] ; then
echo "$j est concourant "
if [ ! -z "`for z in $UBUSECT ; do echo $j|grep $z ; done`" ]; then
CONFLIT=1
else
echo -n "$j correspond aux critères Ubuntu"
fi
break
fi
done
if [ -z "$CONFLIT" ]; then
UBUSTRIP="$UBUSTRIP $i"
fi
else
echo -n "$i conservé dans la source debian seulement"
DEBIAN="$DEBIAN $i"
fi
done
}

base_mstrap_conf() {
LIST=$UBUNTU
cleanlist
UBUNTU=$LIST

TAG=Ubuntu-Full
PKGLIST=$UBUNTU
SUITE=maverick
mstrap_conf

LIST=$DEBIAN
cleanlist
DEBIAN=$LIST

TAG=Debian-Full
PKGLIST=$DEBIAN
SOURCE=http://ftp.debian.org/debian
KEYRING=debian-archive-keyring
SUITE=sid
mstrap_conf

}

conc_mstrap_conf() {

cmplist

LIST=$UBUSTRIP
cleanlist
UBUSTRIP=$LIST

TAG=Ubuntu-Strip
PKGLIST=$UBUSTRIP
SUITE=maverick
mstrap_conf


LIST=$DEBIAN
cleanlist
DEBIAN=$LIST

TAG=CleQC-Debian-Ubuntu
PKGLIST=$DEBIAN
SOURCE=http://ftp.debian.org/debian
KEYRING=debian-archive-keyring
SUITE=sid
mstrap_conf
}

section_mstrap_conf() {

createsect

LIST=$DEBIAN
WRITESECT=1
list_by_section
DEBSTRIP=$STRIPLIST
#write section file with package

LIST=$DEBSTRIP
cleanlist
DEBSTRIP=$LIST


TAG=CleQC-Base
PKGLIST=$DEBSTRIP
SOURCE=http://ftp.debian.org/debian
KEYRING=debian-archive-keyring
SUITE=sid
mstrap_conf

sortcontent

removesect
}

#removesect

remove_priorities

remove_source

remove_dictionnaire

embedded_source

sources_list

dynamic_embed

base_mstrap_conf

#conc_mstrap_conf

#section_mstrap_conf
