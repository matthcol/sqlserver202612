# Les origines : algèbre relationnelle et premiers prototypes (1969-1979)

## 1969-1970 — Edgar F. Codd et le modèle relationnel

Edgar Frank "Ted" Codd, chercheur chez **IBM** (San Jose Research Laboratory), publie en 1970 l'article fondateur :
*« A Relational Model of Data for Large Shared Data Banks »* (Communications of the ACM, juin 1970).

- Il propose de représenter les données sous forme de **relations** (tables mathématiques), indépendamment de leur implémentation physique.
- Il définit l'**algèbre relationnelle** : un petit ensemble d'opérateurs (sélection, projection, union, différence, produit cartésien, jointure, etc.) permettant de manipuler ces relations.
- Objectif : garantir l'**indépendance physique/logique des données**, contre les modèles hiérarchiques (IMS) et réseau (CODASYL) dominants à l'époque.

IBM, qui vend déjà IMS (un SGBD hiérarchique très rentable), est en interne réticent — Codd doit batailler pour obtenir des moyens de recherche.

## 1973-1979 — System R, le prototype IBM

Un petit groupe de recherche IBM à San José (Don Chamberlin, Raymond Boyce, Jim Gray, Patricia Selinger, Bruce Lindsay...) lance le **projet System R** pour prouver qu'un SGBD relationnel peut être performant en pratique, pas seulement correct en théorie.

- **1974** : Chamberlin et Boyce publient le langage **SEQUEL** (*Structured English Query Language*), pensé pour être lisible par des non-informaticiens.
- Pour des raisons de marque déposée (SEQUEL appartenait à une autre société, Hawker Siddeley), le nom est raccourci en **SQL**.
- 1975-1979 : System R est testé en interne et chez des clients pilotes (banques). Il valide la faisabilité d'un optimiseur de requêtes coût-based (travaux de Selinger) et du contrôle de concurrence par verrouillage.
- System R ne sera jamais commercialisé tel quel, mais il devient la base directe de **SQL/DS** puis **DB2** (voir [03-ibm-db2.md](03-ibm-db2.md)).

## En parallèle à Berkeley : le projet Ingres (1973-1979)

À l'université de Berkeley, Michael Stonebraker et Eugene Wong lancent le projet **INGRES** (*Interactive Graphics and Retrieval System*), largement financé par des fonds publics — contrairement à System R, le code est diffusé librement.

- Ingres n'utilise pas SQL mais un langage concurrent : **QUEL**.
- Le projet forme toute une génération de chercheurs et donne naissance, bien plus tard, au projet **POSTGRES** (1986), ancêtre direct de PostgreSQL (voir [07-postgresql.md](07-postgresql.md)).
- Le code d'Ingres sera aussi à l'origine commerciale de la société **Relational Technology Inc.** (produit Ingres, toujours commercialisé aujourd'hui sous le nom Actian Ingres).

## 1977-1979 — Oracle prend tout le monde de vitesse

En lisant les publications de Codd et de l'équipe System R (notamment un article décrivant System R présenté à une conférence), **Larry Ellison**, **Bob Miner** et **Ed Oates** fondent en 1977 *Software Development Laboratories*, qui deviendra Relational Software Inc. puis **Oracle Corporation**.

- Ils ne travaillent pas pour IBM et n'ont pas à attendre un produit interne : en **1979**, ils livrent **Oracle V2**, le **premier SGBD relationnel SQL commercialisé** — deux ans avant SQL/DS d'IBM.
- Détail notable : il n'y a jamais eu d'« Oracle V1 » commercialisé, le nom V2 étant un choix marketing pour paraître plus mature.

## À retenir

| Jalon | Date | Lieu |
|---|---|---|
| Article de Codd (algèbre relationnelle) | 1970 | IBM San Jose |
| Langage SEQUEL → SQL | 1974 | IBM System R |
| Projet Ingres / QUEL | 1973-1979 | UC Berkeley |
| Oracle V2 (1er SQL commercial) | 1979 | Relational Software Inc. |
| SQL/DS (1er produit SQL d'IBM) | 1981 | IBM |
