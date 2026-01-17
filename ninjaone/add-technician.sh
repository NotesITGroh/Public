#!/bin/bash
# Variablen
NINJA_CLI=/opt/NinjaRMMAgent/programdata/ninjarmm-cli

# Prüfen, ob das Skript mit Root-Rechten ausgeführt wird
if [[ $EUID -ne 0 ]]; then
   echo "#! Dieses Skript muss mit Root-Rechten ausgeführt werden."
   exit 1
fi

# Prüfen, ob das Skript einen Namen übergeben wurde
if [ $# -eq 0 ]; then
    echo "#! Bitte geben Sie den Benutzernamen als Parameter ein."
    echo "Beispiel: sudo ./addtechnican.sh.sh '<Benutzername>'"
    exit 1
fi
ADMINNAME=$1

# Prüfen on sudo installiert ist
CENTOS=$( cat /etc/os-release | grep -c "CentOS")
if [ $CENTOS -gt 0 ]; then
    SUDOINSTALLED=$(rpm -q sudo | grep -c "nicht")
    if [ $SUDOINSTALLED -eq 1 ]; then
        echo "## Packet sudo ist installiert..."
        SUDO=1
    else
        echo "## Packet sudo ist NICHT installiert..."
        SUDO=0
    fi
else
    SUDOINSTALLED=$( dpkg -s sudo | grep -c "installed")
    if [ $SUDOINSTALLED -eq 1 ]; then
        echo "## Packet sudo ist installiert..."
        SUDO=1
    else
        echo "## Packet sudo ist NICHT installiert..."
        SUDO=0
    fi
fi

# Prüfen on zsh installiert ist
if [ ! -f "/bin/zsh" ] ; then
    ZSH=0
else
    ZSH=1
fi

# Hole Loginname von Ninja
LOGINAME=$($NINJA_CLI get "Linux Administratoren" "$ADMINNAME" LinuxAdminLoginname)
if [ -z $LOGINAME ]; then
        echo "#! Angegebener Name $ADMINNAME nicht korrekt!"
        exit 1
fi

# Hole Pupkey von Ninja
PUBLICKEY=$($NINJA_CLI get "Linux Administratoren" "$ADMINNAME" LinuxAdminPubkey)
if [ -z "$PUBLICKEY" ]; then
        echo "#! Kein Puplic Key für Linux Administartor $ADMINNAME vorhanden"
        exit 1
fi

# Benutzer erstellen
if [ "$ZSH" = "1" ]; then
    useradd -m $LOGINAME --shell /bin/zsh
    yes | cp -R ~/.oh-my-zsh /home/$LOGINAME/
    cp ~/.zshrc /home/$LOGINAME/.zshrc
    echo "## User $LOGINNAME angelegt; Shell ZSH wird verwendet..."
else
    useradd -m $LOGINAME --shell /bin/bash
    echo "## User $LOGINNAME angelegt; Shell BASH wird verwendet..."
fi

# SSH-Authentifizierungsschlüssel hinzufügen
mkdir -p /home/$LOGINAME/.ssh
echo $PUBLICKEY >> /home/$LOGINAME/.ssh/authorized_keys
chown -R $LOGINAME:$LOGINAME /home/$LOGINAME/
chmod 700 /home/$LOGINAME/.ssh
chmod 600 /home/$LOGINAME/.ssh/authorized_keys
echo "## SSH Authorized key für User $LOGINNAME eingetragen..."

# Benutzer in die sudo-Gruppe aufnehmen
if [ $CENTOS -gt 0 ]; then
    usermod -aG wheel $LOGINAME
else
    usermod -aG sudo $LOGINAME
fi

echo "Benutzer $LOGINAME wurde erfolgreich erstellt und kann jetzt 'su' und 'sudo' nutzen."
