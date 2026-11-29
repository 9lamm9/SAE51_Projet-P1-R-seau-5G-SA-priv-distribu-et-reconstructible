# Journal de travail – Lounes (lot L1 : architecture, adressage, justification)

> À compléter à chaque séance : date, ce qui a été fait, fichiers et commits concernés, décisions, points ouverts.
> Ce journal sert à remplir la **fiche de contributions** (3 contributions principales avec un renvoi vers un fichier ou un commit).

---

## 2026-11-25 – Mise en place du lot L1

### Point de départ (état du dépôt)
- Présents : `README.md` (membres, répartition des lots), `P1_cahier_des_charges.pdf`, `schéma.txt` (3 hôtes de service + contrôleur, 3 VLAN, pool UE 10.45.0.0/16), `schéma-explicatif.png`, `manifest.yml` (versions), `core/`, `ue-gnb/` et `dn/docker-compose.yml`.
- Absents : les configurations Open5GS (`core/config/`), UERANSIM (`ue-gnb/config/`) et la page du DN (`dn/html/`).

### Ce qui a été fait
1. **Analyse du cahier des charges** pour le lot L1 : O1 (architecture distribuée justifiée face à au moins une alternative), invariants (N2/N3 sur un réseau réel, DN distinct au-delà de l'UPF), versions figées et justifiées, aucun secret dans le dépôt.
2. **`architecture/architecture.md`** :
   - placement des fonctions par hôte (option A : cœur centralisé sur srv-core, gNB+UE sur srv-ue, DN sur srv-dest, srv-ctrl pour l'automatisation) et diagramme Mermaid ;
   - 6 justifications du découpage, dont « un conteneur par NF » pour isoler la fonction en panne ;
   - **comparaison avec 3 alternatives** (B : UPF déporté en périphérie avec N4 sur le réseau ; C : mono-hôte ; D : 2 hôtes) sur 8 critères pondérés. Décision : A, avec B conservée comme extension facultative ;
   - tableau des choix techniques justifiés : Docker, `network_mode: host` (SCTP/GTP-U sans NAT Docker), versions, 3 VLAN, routage sans NAT vers le DN, secrets hors dépôt, MTU 1400 ;
   - registre de 6 risques d'architecture avec leurs parades.
3. **`architecture/plan-adressage.md`** : VLAN, adresses des hôtes, adresses SBI du cœur (valeurs par défaut d'Open5GS conservées), matrice des 9 flux (F1 à F9), pare-feu minimal, routage et sysctl, réserve d'adresses pour l'option B, **tableau des paramètres qui doivent concorder** entre gnb.yaml, ue.yaml, amf.yaml, smf/upf.yaml, nrf.yaml et la base, gestion des secrets.
4. **`architecture/parametres.yml`** : source unique de vérité pour l'automatisation (L2/L3) : adresses, VLAN, SBI, interfaces N2/N3/N4/N6, PLMN 001/01, TAC 1, slice 1/000001, DNN internet, MTU, liste des conteneurs. Validé avec un parseur YAML.
5. **`architecture/chemin-et-diagnostic.md`** (demande : « chemin d'accès, séparer les conteneurs pour le diagnostic, pour tester quelle fonction rate ») :
   - diagramme de séquence de l'accès complet (PFCP, NG Setup, enregistrement, session PDU) ;
   - chemin d'un paquet en 11 étapes, avec les adresses, l'encapsulation GTP-U (+44 octets) et les points de capture ;
   - tableau de diagnostic en 12 étapes : fonction/conteneur, preuve, causes, correction (méthode R5.03) ;
   - catalogue de 11 incidents provoqués possibles pour E4, avec l'étape en échec attendue.
6. **`architecture/diag/diag-chemin.sh`** : script de diagnostic en 12 étapes, lancé depuis srv-ctrl par SSH. Il teste chaque conteneur et chaque interface dans l'ordre du chemin et affiche la fonction en échec. Code de sortie = première étape en échec.
   - Tests réalisés hors maquette avec des commandes simulées (docker, ss, ip, ping, curl) : cas nominal → code 0 (42 contrôles OK) ; AMF arrêtée → code 3, fonction `amf`.
   - Corrigé pendant les tests : le contrôle SCTP vérifie d'abord l'écoute sur 38412 et ne regarde le module noyau qu'en cas d'échec.
7. **README principal** : ajout d'une section « Architecture » qui renvoie vers ce dossier.
8. **Relecture avant publication** : correction des numéros d'étapes cités dans le registre des risques (étapes 6, 7 et 11 du script), et récupération du code de sortie du script via `${PIPESTATUS[0]}` dans l'exemple avec `tee`.
9. **Publication sur `main`**, un commit par fichier, préfixés « L1 (Lounes) : » pour la fiche de contributions. Chaque fichier publié a été comparé octet par octet à la version de travail.

### Décisions prises
- Architecture A retenue. B (UPF déporté) devient une extension facultative ; ses adresses sont réservées (srv-upf .50, VLAN 40 pour N4).
- Pas de NAT sur N6 : le DN voit les vraies adresses UE (mesures attribuables).
- Adresses SBI par défaut d'Open5GS conservées : on ne modifie que `ngap.server`, `gtpu.server` et le pool de sessions.
- MTU de l'UE à 1400 recommandé (lien avec O5).

### Points signalés aux autres lots
- L3 (Ethan) : `ue-gnb/docker-compose.yml`, le service `ue` a `volumes:` vide (il manque `- ./config:/etc/ueransim`) ; `ue-gnb/config/` et `dn/html/` sont manquants.
- L2 (Alexis) : `core/config/` manquant ; utiliser les adresses de `parametres.yml`.
- Manifeste : `networkstatic/iperf3:latest` n'est pas figé, il faut le remplacer par un digest.
- L4 (Mohamed) : `diag-chemin.sh` peut être réutilisé ou intégré à la recette.

### Reste à faire (lot L1)
- [ ] Valider `diag-chemin.sh` sur la vraie maquette (formulation exacte des journaux des images gradiant) avant le J2.
- [ ] Faire valider par l'équipe les critères et poids de la comparaison, et l'intégrer à la note de faisabilité J1.
- [ ] Relever une capture N2/N3 de référence (numéros de trame) pour les « trois preuves clés » du J2.
- [ ] Rédiger la partie « Architecture et justification » du rapport à partir de ces fichiers.

---

## 2026-11-25 (après-midi) – Scripts de déploiement, un par VM (dossier `deploy/`)

Les autres lots n'ayant pas commencé, la base du déploiement est faite à partir du plan L1, pour pouvoir monter les VM depuis zéro.

### Ce qui a été fait
1. **Étude des images du manifeste** (dépôt Gradiant/5g-images) :
   - `gradiant/open5gs:2.7.7` tourne en utilisateur non root, et son script d'entrée crée `ogstun` avec du NAT et des `sysctl` (il échoue sans privilèges) ;
   - `gradiant/ueransim` attend `gnb`/`ue` comme premier argument. Avec `command: ["nr-gnb", ...]` (le compose actuel de `ue-gnb/`), il ne lance rien de correct.
   - Décision : les scripts **remplacent le point d'entrée** par le binaire de la fonction (`open5gs-amfd`, `nr-gnb`…). `ogstun` est créé par l'hôte (service `sae51-net`), et l'UPF tourne en root avec `NET_ADMIN` + `/dev/net/tun`.
2. **`deploy/commun.sh`** : paramètres (repris de `parametres.yml`), choix automatique des cartes réseau (la carte Internet n'est jamais modifiée ; options `IF_*`, `VLAN_TRUNK`, `SINGLE_NIC`), réseau persistant via le service systemd `sae51-net`, sysctl, SCTP, installation de Docker, images avec **cache hors ligne** (`--save-cache`), secrets K/OPc hors Git, écriture « seulement si le contenu change », **compteur de changements** (E2) et historique `/var/log/sae51/executions.csv`.
3. **`deploy/srv-core.sh`** : génère les 11 configurations Open5GS (format 2.7, adresses de `plan-adressage.md`) et le compose (un conteneur par fonction), provisionne l'abonné dans MongoDB (mise à jour seulement si besoin) et vérifie l'écoute N2/N3.
4. **`deploy/srv-ue.sh`** : `gnb.yaml`, `ue.yaml` (mode 600, contient les clés) et le compose. Attend `uesimtun0`, règle le MTU à 1400 et teste un ping de bout en bout.
5. **`deploy/srv-dest.sh`** : nginx + iperf3 et route retour `10.45.0.0/16 via 10.30.0.10`.
6. **`deploy/srv-ctrl.sh`** et **`deploy/deploy-all.sh`** : reconstruction complète en **une commande** depuis srv-ctrl (copie par SSH, ordre DN → cœur → accès), puis recette `diag-chemin.sh`. Les mesures sont ajoutées à `resultats/reconstructions.csv` (E1/E2).
7. **Docker configuré avec `"iptables": false`** : sinon Docker passe la chaîne FORWARD en DROP, et l'UE s'attache sans que les paquets traversent l'UPF. C'est un risque identifié pendant l'écriture.
8. **`deploy/README.md`** : guide de création des 4 VM (cartes réseau pour VirtualBox, VMware et Proxmox), ordre de lancement, mode hors ligne.

### Tests réalisés (hors VM, commandes système simulées)
- Syntaxe bash de tous les scripts, YAML des 11 configurations Open5GS, de `gnb.yaml`/`ue.yaml` et des 3 compose validés (`docker compose config`).
- Idempotence : un second passage de srv-dest, srv-ue et srv-ctrl donne **0 changement**. Pour srv-core, il reste 1 changement, qui vient de l'environnement de test (pas de module SCTP).
- Le script JavaScript de provisionnement de l'abonné a été exécuté sur une base simulée : création au 1er passage, « déjà provisionné » au 2e.
- Choix des cartes testé pour 4, 3, 2 et 1 carte(s) et en mode trunk 802.1Q.
- `deploy-all.sh` testé avec un SSH simulé : copie du code et des secrets, appel des scripts, ligne CSV.
- **Non testé : le démarrage réel des conteneurs.** Les images Docker n'étaient pas téléchargeables depuis l'environnement de travail ; c'est à valider sur les VM.

### Reste à faire
- [ ] Créer les 4 VM (voir `deploy/README.md`) et lancer les scripts. Noter les erreurs éventuelles ici.
- [ ] Reporter le digest d'iperf3 (`/var/log/sae51/versions.txt`) dans `manifest.yml`.
- [ ] Prévoir le cache des paquets Docker (`.deb`) pour l'état initial de la soutenance.
- [ ] Prévenir Alexis (L2), Ethan (L3) et Mohamed (L4) : `deploy/` remplace les compose de `core/`, `ue-gnb/` et `dn/`, qui sont incomplets ; ils peuvent reprendre et améliorer ces scripts.

---

## 2026-11-29 – Mise en place des 4 VM VirtualBox et vérification de bout en bout

### Ce qui a été fait (sur le PC de Lounes, VirtualBox)
1. **VM de base `sae51-base`** : Debian **12.15** (`debian-12.15.0-amd64-netinst.iso`, site officiel cdimage.debian.org), installation automatique VirtualBox (utilisateur `sae51`, 2 vCPU, 2 Go, disque 20 Go). L'installation automatique de VirtualBox ajoute un bureau GNOME : le démarrage est passé en mode texte pour économiser la RAM.
2. **`deploy/vm/base.sh`** (nouveau) lancé sur la base : clavier français, mode texte, connexion automatique root sur tty1 (retirable avec `sae fin`), NetworkManager écarté des cartes enp0s8/9/10 et des tunnels, dépôt cloné dans `/root/sae51`, Docker installé et **toutes les images du manifeste téléchargées** (les tags `gradiant/open5gs:2.7.7`, `gradiant/open5gs-webui:2.7.7` et `gradiant/ueransim:3.2.6` existent bien).
3. **`deploy/vm/sae`** (nouveau) : commande `sae dest|core|ue|ctrl|cle|diag|fin`, sans caractères spéciaux, pour piloter chaque VM depuis sa console. Les clés de l'abonné passent de srv-core à srv-ue, et la clé SSH de srv-ctrl vers les autres VM, **automatiquement par le VLAN 10** (serveur temporaire de 30 min). Rien n'est recopié à la main.
4. **4 clones liés** de la base, avec de nouvelles adresses MAC et les cartes de `deploy/README.md` :

| VM | RAM | Carte 1 | Carte 2 | Carte 3 | Carte 4 |
|----|-----|---------|---------|---------|---------|
| srv-ctrl | 1 Go | NAT | sae51-vlan10 | — | — |
| srv-core | 3 Go | NAT | sae51-vlan10 | sae51-vlan20 | sae51-vlan30 |
| srv-ue | 2 Go | NAT | sae51-vlan10 | sae51-vlan20 | — |
| srv-dest | 1 Go | NAT | sae51-vlan10 | sae51-vlan30 | — |

5. **Déploiement** dans l'ordre `sae dest` (13 s, 11 changements), `sae core` (23 s, 26 changements, 13 conteneurs démarrés, abonné provisionné, N2 et N3 à l'écoute), `sae ue` (17 s, clés récupérées automatiquement, `uesimtun0 = 10.45.0.2`, ping de l'UE vers 10.30.0.20 OK), `sae ctrl` (9 s), puis `sae cle` sur les 3 autres VM.
6. **Idempotence (E2)** : un second `sae dest` donne **0 changement en 3 s**.
7. **Recette complète depuis srv-ctrl (`sae diag`) : 42 contrôles OK, 0 en échec, « Réseau fonctionnel de bout en bout »**. Les 12 étapes sont validées, y compris NG Setup, l'enregistrement de l'UE, la session PDU, le ping et le HTTP 200 via le tunnel. Les messages des journaux des images gradiant correspondent bien à ceux attendus par le script. Le journal est dans `/root/sae51/resultats/diag/` sur srv-ctrl.
8. **Export `Documents\sae51-base.ova`** de la VM de base pour les camarades : même Debian 12.15, même Docker, mêmes images.

### Problèmes rencontrés et corrections
- La saisie au clavier dans les consoles VirtualBox depuis un PC AZERTY arrivait en QWERTY dans Debian : passage au clavier français par `base.sh`. Le réglage n'était pas toujours gardé au redémarrage, d'où l'ajout de `setupcon --save` dans `base.sh`, déjà appliqué sur la base exportée.
- Démarrer les 4 VM en même temps a fait échouer 3 démarrages (« session aborted ») : il faut les démarrer une par une.

### Pour les camarades
1. VirtualBox → Fichier → Importer un appareil virtuel → `sae51-base.ova`. Le mot de passe de `sae51` et de `root` est à demander à Lounes.
2. Cloner l'appareil 4 fois (clone lié, nouvelles adresses MAC) et régler les cartes comme dans le tableau ci-dessus.
3. Démarrer les VM une par une et taper dans chaque console : `sae dest`, `sae core`, `sae ue`, `sae ctrl`, puis `sae cle` sur dest/core/ue et `sae diag` sur ctrl.

### Reste à faire
- [ ] Reporter le digest exact d'iperf3 (`/var/log/sae51/versions.txt` sur srv-dest) dans `manifest.yml`.
- [ ] Tester un incident provoqué (par exemple `docker stop open5gs-amf`) et vérifier que `sae diag` désigne bien l'étape 3 (amf).
- [ ] Lancer `sae fin` sur les VM avant la soutenance (retire la connexion automatique root).
