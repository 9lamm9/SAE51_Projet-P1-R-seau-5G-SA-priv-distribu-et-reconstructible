#!/usr/bin/env bash
# =============================================================================
# deploy/vm/base.sh - Prépare la VM VirtualBox de base « sae51-base » (Debian 12.15)
# AVANT de la cloner en srv-ctrl, srv-core, srv-ue et srv-dest.
#   - clavier français (console et graphique), démarrage en mode texte
#   - connexion automatique root sur tty1 (pratique pendant la mise en place ; `sae fin` la retire)
#   - NetworkManager ne touche pas aux cartes des VLAN (enp0s8/9/10) ni aux tunnels
#   - git, dépôt cloné dans /root/sae51, commande `sae`
#   - Docker installé et images du manifeste téléchargées une fois pour toutes
#
#   wget -O b https://raw.githubusercontent.com/9lamm9/SAE51_Projet-P1-R-seau-5G-SA-priv-distribu-et-reconstructible/main/deploy/vm/base.sh
#   bash b
# =============================================================================
set -euo pipefail
REPO_URL=https://github.com/9lamm9/SAE51_Projet-P1-R-seau-5G-SA-priv-distribu-et-reconstructible.git
R=/root/sae51
[[ $EUID -eq 0 ]] || { echo "à lancer en root"; exit 1; }

echo "== Clavier français"
sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="fr"/; s/^XKBVARIANT=.*/XKBVARIANT="latin9"/' /etc/default/keyboard
setupcon --force --save -k 2>/dev/null || true   # --save : garde le clavier FR au démarrage

echo "== Démarrage en mode texte (économise la RAM des 4 VM)"
systemctl set-default multi-user.target

echo "== Connexion automatique root sur tty1 (retirée par : sae fin)"
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat >/etc/systemd/system/getty@tty1.service.d/sae51-autologin.conf <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root --noclear %I $TERM
EOF

echo "== NetworkManager : laisser les cartes des VLAN et les tunnels aux scripts"
if [[ -d /etc/NetworkManager ]]; then
  mkdir -p /etc/NetworkManager/conf.d
  cat >/etc/NetworkManager/conf.d/99-sae51.conf <<'EOF'
[keyfile]
unmanaged-devices=interface-name:enp0s8;interface-name:enp0s9;interface-name:enp0s10;interface-name:ogstun;interface-name:uesimtun*
EOF
  systemctl reload NetworkManager 2>/dev/null || true
fi

echo "== Outils et dépôt"
DEBIAN_FRONTEND=noninteractive apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git curl ca-certificates python3 sudo >/dev/null
if [[ -d $R/.git ]]; then git -C "$R" pull -q --ff-only; else git clone -q "$REPO_URL" "$R"; fi
install -m 755 "$R/deploy/vm/sae" /usr/local/bin/sae

echo "== Docker et images (les clones n'auront rien à télécharger)"
bash -c "source '$R/deploy/commun.sh'; check_os; install_docker; ensure_images \"\$IMG_OPEN5GS\" \"\$IMG_WEBUI\" \"\$IMG_MONGO\" \"\$IMG_UERANSIM\" \"\$IMG_NGINX\" \"\$IMG_IPERF3\""
cat /var/log/sae51/versions.txt

apt-get clean
echo
echo "Base prête. Éteindre (poweroff), puis cloner en srv-ctrl, srv-core, srv-ue, srv-dest."
