# SAE 51 P1 – Réseau 5G SA privé distribué et reconstructible


### Membres


- Lounes
- Ethan
- Alexis
- Mohamed
- Chaima

### Répartition des rôles


| Lot     | Responsabilité                                         |
| ------- | ------------------------------------------------------ |
| L1 Lounes  | Architecture, adressage et justification des choix     |
| L2 Alexis  | Automatisation du déploiement du cœur                  |
| L3 Ethan   | Automatisation du gNB, des UE et du réseau de données  |
| L4 Mohamed | Recette automatisée et tests                           |
| L5 Chaima  | Phénomène lié à la distribution, métrologie et analyse |

### Présentation et contraintes du projet


Ce projet à pour but de réaliser une architecture 5G distribuée avec déploiement et recette automatisés. Il sera entièrement logiciel car toute émission d'onde radio est interdite.
Pour la présentation complète avec les objectifs les invariants et les jalons voir le [cahier des charges](P1_cahier_des_charges.pdf).

---

### Architecture (lot L1)

| Hôte | Rôle | Administration (VLAN 10) | Interfaces 5G |
| ---- | ---- | ------------------------ | ------------- |
| srv-ctrl | Automatisation, recette, mesures | 192.168.10.10 | — |
| srv-core | Cœur Open5GS complet (AMF, SMF, UPF, NRF, SCP, AUSF, UDM, UDR, PCF, NSSF, BSF) + MongoDB | 192.168.10.20 | N2/N3 10.20.0.10 (VLAN 20), N6 10.30.0.10 (VLAN 30) |
| srv-ue | gNB + UE UERANSIM | 192.168.10.30 | N2/N3 10.20.0.20 (VLAN 20) |
| srv-dest | Réseau de données (nginx, iperf3) | 192.168.10.40 | N6 10.30.0.20 (VLAN 30) |

Pool d'adresses UE : 10.45.0.0/16 (passerelle `ogstun` 10.45.0.1). Une fonction réseau = un conteneur, pour pouvoir localiser la fonction en panne.

![Le schéma](schéma.png "Schéma du Réseau")

---

### Téléchargement et déploiement de la maquette

La maquette est téléchargeable à l'adresse suivante [https://nextcloud.haaaanetwork.ovh/s/RJJJp8goLGaCDYM](https://nextcloud.haaaanetwork.ovh/s/RJJJp8goLGaCDYM) (zip de 12Go et dossier de 30Go).

Une fois que les machines sont lancées il ne reste plus qu'à relancer les conteneurs avec la commande suivante sur la machine de contrôle (il faut relancer les conteneurs à chaque redémarrage pour ré-établir la connexion GNB <=> AMF).

```bash
cd ~/SAE51_Projet-P1-R-seau-5G-SA-priv-distribu-et-reconstructible/ansible/
ansible-playbook site.yml -KJ
```

