# Déploiement automatisé avec Ansible

### Préparation

Vous pouvez télécharger Ansible sur la machine de contôle avec les commandes suivantes.

```bash
sudo apt install -y pipx
pipx install --include-deps ansible
pipx ensurepath
```

Connecter toutes les machines au réseau d'administration `192.168.10.0/24`.
Connecter le serveur de contrôle à internet pour télécharger le dépot github et les dépendances.

```bash
git clone https://github.com/9lamm9/SAE51_Projet-P1-R-seau-5G-SA-priv-distribu-et-reconstructible/
cd SAE51_Projet-P1-R-seau-5G-SA-priv-distribu-et-reconstructible/ansible/
ansible-galaxy collection install -r requirements.yml
ansible-playbook prepare.yml
```

Vous pouvez couper Internet et passer au déploiement.

---

### Déploiement

Il faut d'abord créer une clef pour pouvoir se connecter aux machines en ssh sans mdp.

```bash
ssh-keygen -t ed25519
for ip in 192.168.10.20 192.168.10.30 192.168.10.40; do ssh-copy-id etudiant@$ip; done
```

Vous pouvez lancer le déploiement automatisé et idempotent avec la comande suivante.
Le mot de passe du compte étudiant et du vault vous seront demandés, vous les connaissez.

```bash
ansible-playbook site.yml -KJ
```
