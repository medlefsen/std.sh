3src@4liod:~/4liod$ echo $RDPATH

3src@4liod:~/4liod$ 3src go go
^C
3src@4liod:~/4liod$ cd ..
3src@4liod:~$ 3src go go
/var/www/3src/src/vendor/4liod/3src: line 47: /home/3src/color.inc: No such file or directory
/var/www/3src/src/vendor/4liod/3src: line 47: /home/3src/command.inc: No such file or directory
/var/www/3src/src/vendor/4liod/3src: line 47: readem: command not found
 /var/www/3src/src/vendor/4liod 
DPATH=/var/www/3src/src/vendor/4liod
Projet en traitement : /var/www/3src/src/vendor/4liod  
error connecting to /tmp/tmux-1008/default (No such file or directory)
3src@4liod:/var/www/3src/src/web/sites$ echo $RDPATH

3src@4liod:/var/www/3src/src/web/sites$ cd ~
3src@4liod:~$ ls -l
total 1989026
-rw-r--r-- 1 3src 3src     215040 Nov  2 17:10  -
lrwxrwxrwx 1 3src 3src         38 Nov  2 22:22  4liod -> /var/www/3src/src/web/sites/3src.4liod
-rw-r----- 1 3src 3src  429861690 Nov  2 18:49  4liod-2nov25-arc-src-stripped.tar.gz
-rw-r----- 1 3src 3src 1487730587 Nov  2 22:45  4liod-2nov25-arc-src.tar.gz
-rw-r----- 1 3src 3src   91392000 Nov  2 18:22  4liod-2nov25.tar.gz
-rw-r--r-- 1 3src 3src         99 Jan 29  2025  awkprof.out
-rw-r--r-- 1 3src 3src     405971 May  9  2025  cat_de_tous_les_fichiers_prioritaire.txt
-rw-r--r-- 1 3src 3src     411820 May  7  2025  cat-vendor_4liod.printable
-rw-r--r-- 1 3src 3src     422302 May  7  2025  cat-vendor_4liod.txt
drwxr-xr-x 2 3src 3src          2 Nov  2 21:13  conductor
-rw-r--r-- 1 3src 3src   19058132 Jul  3 13:45  core.tar.gz
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Desktop
-rw-r--r-- 1 3src 3src        250 May  9  2025  divertion.gen
-rw-r--r-- 1 3src 3src        294 May  9  2025  divertion.ver
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Documents
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Downloads
drwx------ 2 3src 3src          3 May 30 00:45  drush-backups
drwxr-xr-x 5 3src 3src          5 May 12  2025  eca_dbug
drwxr-xr-x 3 3src 3src          3 Jan 28  2025  files
-rw-r--r-- 1 3src 3src          0 May 24 14:46  find.tree
-rw-r--r-- 1 3src 3src    1516293 May  6  2025 'Liste de Prix.xlsx'
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Music
-rw-r--r-- 1 3src 3src      10682 May 12  2025  nested_mknested_combined.sh
-rw-r--r-- 1 3src 3src       2772 May  6  2025  omega-20250506-v1.0.2.patch
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Pictures
-rw-r--r-- 1 3src 3src    1154538 May  6  2025  pn.csv
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Public
-rw-r--r-- 1 3src 3src    5314560 Nov  3 21:30  recent_files.tar
-rw-r--r-- 1 3src 3src    1172908 Nov  3 21:27  recent_files.tar.gz
-rw-r--r-- 1 3src 3src      43493 Nov  4 00:12  recent_files-triangle.tar.gz
drwxr-xr-x 2 3src 3src          4 Nov  2 16:45  root@3src.com
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Templates
drwxr-xr-x 2 3src 3src          4 May 25 09:01  test@test
-rw-r--r-- 1 3src 3src    4792320 May  7  2025  tree-3src@4liod
-rw-r--r-- 1 3src 3src    3883008 May  7  2025  tree:3src@4liod
-rw-r--r-- 1 3src 3src   12779816 May  7  2025  tree-3src_com.txt
-rw-r--r-- 1 3src 3src      53238 May 11  2025  tree.txt
drwxr-xr-x 2 3src 3src          2 Sep  8 10:28  Videos
drwxr-xr-x 2 3src 3src          2 Feb  2  2025  web
drwxr-xr-x 2 3src 3src          2 Jan 29  2025  z._.
3src@4liod:~$ exit
exit
3src@4liod:~$ ls
 -                                      cat_de_tous_les_fichiers_prioritaire.txt   divertion.gen   files                         Pictures                       root@3src.com       tree.txt
 4liod                                  cat-vendor_4liod.printable                 divertion.ver   find.tree                     pn.csv                         Templates           Videos
 4liod-2nov25-arc-src-stripped.tar.gz   cat-vendor_4liod.txt                       Documents      'Liste de Prix.xlsx'           Public                         test@test           web
 4liod-2nov25-arc-src.tar.gz            conductor                                  Downloads       Music                         recent_files.tar               tree-3src@4liod     z._.
 4liod-2nov25.tar.gz                    core.tar.gz                                drush-backups   nested_mknested_combined.sh   recent_files.tar.gz            tree:3src@4liod
 awkprof.out                            Desktop                                    eca_dbug        omega-20250506-v1.0.2.patch   recent_files-triangle.tar.gz   tree-3src_com.txt
3src@4liod:~$ cd 4liod
3src@4liod:~/4liod$ ls /home/
2di  3src  3srccloud  3src-home  4liod  alain  aliod  bwzfs2copy.sh  cam  com3src  explorez  go  linuxlocker  mbenzca  spamd  test_  testsite  usermail  www-data
3src@4liod:~/4liod$ ls ../
1R.tar.gz                             bin            defuse         firebase       lcobucci      mikehaertl     opigno      phpowermove  sebastian                                             webonyx
3src                                  brick          dflydev        galbar         league        monolog        opis        phpseclib    statement.patch                                       wikimedia
4liod                                 chi-teck       doctrine       google         m4tthumphrey  mtownsend      orhanerday  platformsh   steverhoades                                          willdurand
4liod-2nov25-arc-src-stripped.tar.gz  clue           dompdf         grasmash       maennchen     mustangostang  paragonie   psr          strap_context.md                                      yethee
4liod-int                             cocur          dragonmantank  grpc           markbaker     namshi         pear        psy          stripe                                                zeichen32
4liod.tar.gz                          commerceguys   drupal         guzzlehttp     markrogoyski  nette          phenx       ralouphie    symfony
albertofem                            composer       drush          illuminate     masterminds   nikic          phootwork   ramsey       twig
allcode.txt                           consolidation  easyrdf        justinrainbow  matomo        npm-asset      php-http    rize         ultra-nested-model.sh
asm89                                 cweagans       egulias        kint-php       mck89         nyholm         phpoffice   sabberworm   warp-terminal_0.2025.03.12.08.02.stable.03_amd64.deb
autoload.php                          cypresslab     enshrined      laravel        mglaman       openai-php     phpoption   sainsburys   webmozart
3src@4liod:~/4liod$ ls ~/
 -                                      cat_de_tous_les_fichiers_prioritaire.txt   divertion.gen   files                         Pictures                       root@3src.com       tree.txt
 4liod                                  cat-vendor_4liod.printable                 divertion.ver   find.tree                     pn.csv                         Templates           Videos
 4liod-2nov25-arc-src-stripped.tar.gz   cat-vendor_4liod.txt                       Documents      'Liste de Prix.xlsx'           Public                         test@test           web
 4liod-2nov25-arc-src.tar.gz            conductor                                  Downloads       Music                         recent_files.tar               tree-3src@4liod     z._.
 4liod-2nov25.tar.gz                    core.tar.gz                                drush-backups   nested_mknested_combined.sh   recent_files.tar.gz            tree:3src@4liod
 awkprof.out                            Desktop                                    eca_dbug        omega-20250506-v1.0.2.patch   recent_files-triangle.tar.gz   tree-3src_com.txt
3src@4liod:~/4liod$ cd ..
3src@4liod:~$ cd ..
3src@4liod:/home$ ls
2di  3src  3srccloud  3src-home  4liod  alain  aliod  bwzfs2copy.sh  cam  com3src  explorez  go  linuxlocker  mbenzca  spamd  test_  testsite  usermail  www-data
3src@4liod:/home$ cd 4liod
3src@4liod:/home/4liod$ ls
3src.git                 cleqc.sh                 deploy             fr33.po       hotkeys.jquery.json  load.environment.php          OneSignalSDKWorker.js                      README.md       third-last.po
4LIOD-full-21janvier.po  composer.json            diff               fr35.po       index.php            __MACOSX                      OneSignal-Web-SDK-HTTPS-Integration-Files  recipes         update.php
archives                 composer.json.orig       drush              fr-3src-2.po  install.3src         main.zip                      package.json                               robot.php       vendor
autoload.php             composer.libraries.json  example.gitignore  fr40.po       INSTALL.txt          manifest.json                 package-lock.json                          robots.txt      web
awkprof.out              composer.lock            files              fr41.po       IP-log-20-janvier    mod-list.txt                  patches                                    scripts         web.config
bin                      composer.lock.orig       fix-permissions    fr42.po       libraries            node_modules                  phpunit.xml.dist                           second-last.po  z._.
certbot.3src             config                   fr29.po            home          LICENSE              OneSignalSDKUpdaterWorker.js  private                                    strings.txt
3src@4liod:/home/4liod$ echo $RDPATH

3src@4liod:/home/4liod$ 
3src@4liod:/home/4liod$ touch WALKING_THROUGH_THE_SYSTEM.md
touch: cannot touch 'WALKING_THROUGH_THE_SYSTEM.md': Permission denied
3src@4liod:/home/4liod$ sudo nano WALKING_THROUGH_THE_SYSTEM.md
[sudo] password for 3src: 
3src@4liod:/home/4liod$ source ./bashrc
-bash: ./bashrc: No such file or directory
3src@4liod:/home/4liod$ source .bashrc
3src@4liod:/home/4liod$ echo $RDPATH

3src@4liod:/home/4liod$ nano ~/.bashrc 
3src@4liod:/home/4liod$ source ~/.bashrc
✅ Environnement ROMiii activé
STDSH_PATH=/home/cam/4liod/1R/LIBS
3src@4liod:/home/4liod$ echo $RDPATH
/home/cam/4liod/1R/3SRC
3src@4liod:/home/4liod$ nano WALKING_THROUGH_THE_SYSTEM.md
3src@4liod:/home/4liod$ rm WALKING_THROUGH_THE_SYSTEM.md 
rm: remove write-protected regular file 'WALKING_THROUGH_THE_SYSTEM.md'? y
rm: cannot remove 'WALKING_THROUGH_THE_SYSTEM.md': Permission denied
3src@4liod:/home/4liod$ sudo rm WALKING_THROUGH_THE_SYSTEM.md 
3src@4liod:/home/4liod$ cd ~
3src@4liod:~$ cd 4liod
3src@4liod:~/4liod$ mv ../WALKING_THROUGH_THE_SYSTEM.md .
mv: cannot stat '../WALKING_THROUGH_THE_SYSTEM.md': No such file or directory
3src@4liod:~/4liod$ mv ~/WALKING_THROUGH_THE_SYSTEM.md .
