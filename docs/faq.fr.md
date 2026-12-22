# Questions fréquentes

[English](faq.md) | **Français**

### Ça marche sous Proxmox VE 8 (Debian 12) ?

Oui. Le nœud A l'a fait tourner sous Proxmox 8.3.x (Debian 12) de mars 2025 à décembre 2026, avec **la même méthode** : la version Debian 11 plus `libssl1.1`. Debian 12 ne fournit qu'OpenSSL 3, donc `libssl1.1` y est nécessaire aussi. La version Ubuntu 24 ne peut pas s'installer sous Debian 12, car elle exige `libcurl4t64`.

### Que se passe-t-il lors de la mise à niveau de Proxmox 8 vers 9 ?

Rien de particulier. Le nœud A est passé de 8.3.5 à 8.4.21 puis 9.3.1 (Debian 12 → 13) le 14/12/2026. L'iSM a continué de fonctionner sans réinstallation ni modification : tous les démarrages depuis se sont connectés. Le paquet `libssl1.1` reste installé pendant la mise à niveau. S'il venait à être retiré, l'iSM s'arrêterait (`Deactivated successfully`) ; il suffit alors de le réinstaller.

### Quels serveurs et quelles versions d'iDRAC ?

Testé uniquement sur **iDRAC 8** (PowerEdge de 13e génération : R230, R730, micrologiciel 2.86.86.86).
- **iDRAC 7** (12e génération) et **iDRAC 9** (14e génération et suivantes) : non testés ici. D'après Dell, l'iSM 5.4.0 est le même logiciel pour ces générations, donc la méthode devrait s'appliquer. Vérifiez que Dell liste votre modèle pour l'iSM 5.4.
- L'article de dépannage de l'iSM de Dell cite les R730/R730xd parmi ses modèles, avec les plateformes iDRAC 7, 8 et 9.

### Quelle licence iDRAC ?

Testé avec **Enterprise**. Dell indique que l'iSM fonctionne aussi avec Express. Certaines fonctions, comme la collecte SupportAssist et certaines actions à distance, dépendent du niveau de licence.

### Faut-il OMSA (OpenManage Server Administrator) ?

Non. L'iSM fonctionne seul. OMSA ajoute un serveur web Java/Tomcat sur le port 1311 et occupe environ 140 Mo de mémoire. Sur un serveur avec un iDRAC Enterprise, il fait double emploi. Sur le nœud A, il a été retiré (`apt-get remove "srvadmin-*"`) sans gêner l'iSM.

### L'iSM gêne-t-il le réseau ou le pare-feu de Proxmox ?

- **Réseau.** Il crée une interface `idrac` (`169.254.0.2/16` ou IPv6 lien local) et ne modifie pas `/etc/network/interfaces`. L'interface web de Proxmox peut afficher cette interface et ajouter `iface idrac inet manual` lors d'un enregistrement du réseau ; c'est sans effet.
- **Pare-feu.** L'iSM a fonctionné avec le pare-feu de Proxmox activé (politique entrante `DROP` au niveau du centre de données), sans règle supplémentaire. Il ne modifie pas le pare-feu (`firewall_enabled=false`).

### Ça marche dans une grappe (cluster) Proxmox ?

Chaque nœud ne parle qu'à son propre iDRAC, par sa liaison USB interne : la grappe ne change donc rien. Les trois nœuds testés ici étaient indépendants, mais tous utilisent les mêmes adresses `169.254.0.x` sans conflit, puisque la liaison ne sort jamais du serveur.

### OpenSSL 1.1 est-il un risque de sécurité ?

OpenSSL 1.1 n'est plus maintenu depuis septembre 2023. Ici, il ne sert qu'aux binaires de l'iSM, qui ne parlent qu'à l'iDRAC local par la liaison USB interne (`169.254.0.1:443`). Le reste du système, Proxmox compris, continue d'utiliser OpenSSL 3. Pour s'en passer, voir la [version Ubuntu 24](alternative-ubuntu24.fr.md), liée à OpenSSL 3 mais non essayée ici.

### Une valeur saisie à la main dans l'iDRAC (nom du système, nom d'hôte) est-elle conservée ?

Non. L'iSM écrit lui-même `System.ServerOS` :
- `HostName` d'après le nom de l'hôte ;
- `OSName` d'après `PRETTY_NAME` dans `/etc/os-release` (« Debian GNU/Linux 13 (trixie) », pas « Proxmox »).

### L'iSM peut-il redémarrer mon hyperviseur tout seul ?

Seulement si le **chien de garde** (watchdog) est actif **et** que son action de reprise est autre chose que `None`. Vérifiez avec `racadm getsysinfo -w` (on attend `Recovery Action = None`), ou coupez-le : `racadm set iDRAC.ServiceModule.WatchdogState Disabled`.

### L'iDRAC affiche encore une ancienne version de l'iSM

C'est un reste d'une ancienne installation, vu avec la 4.1.0.0. Il disparaît dès que le nouvel iSM se connecte. S'il ne se connecte jamais, voir le [dépannage](depannage.md#-limited-functionality-mode---pas-de-connexion-à-lidrac).

### Où trouver les paquets Dell ?

Sur le site de support Dell, page « Pilotes et téléchargements » de votre serveur : iDRAC Service Module 5.4.0 pour Debian 11. Vérifiez-les avec [packages/SHA256SUMS](../packages/SHA256SUMS). La version Debian 11 est un `.deb` de 3,6 Mo. Dans notre cas, les fichiers étaient restés dans `/var/cache/apt/archives/` du premier nœud depuis 2024. Ils ne sont pas inclus dans ce dépôt à cause de la licence Dell. **S'ils disparaissent du site de Dell, ouvrez un signalement (« issue »).**

### Comment signaler un problème ?

Lancez `./scripts/collect-diagnostics.sh` et joignez le résultat à un signalement (« issue »). Le script masque le nom d'hôte, les adresses MAC et les numéros de série. Voir [.github/ISSUE_TEMPLATE](../.github/ISSUE_TEMPLATE/).
