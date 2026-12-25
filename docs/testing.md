# Tests du cœur

## Préversion publiée — build 49

La [préversion v0.2.0-beta.8](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.8), publiée le 25 décembre 2026, distribue le DMG arm64 du build 49 et son fichier SHA-256. Le tag cible `38cfdd9449a07a0bc72532a102824c75f3b4f2b9`. Le [workflow macOS 51705614841](https://github.com/byalmaz/iTelier/actions/runs/51705614841) a réussi tous les contrôles.

Le DMG fait **98 493 753 octets**, avec l’empreinte `75ecee195efabd5ce094677b3635f1141b444dc98b61d95b39c2b18a6c91f069`, identique à celle calculée par GitHub et à celle du fichier public téléchargé sans authentification. Le bundle et le DMG ont été construits depuis une copie propre du commit ; l’app contenue dans le DMG monté en lecture seule est identique au bundle.

## Build 49 — rapport PDF, sauvegardes, reprise des téléchargements, nouvelles versions

Validation locale du 25 décembre 2026 : **210 tests du cœur réussis**, dont 18 nouveaux. Les PDF sont relus avec PDFKit (masquage, pagination, dix langues) ; les sauvegardes sont fictives, avec un vrai index SQLite ; les réponses HTTP sont simulées.

La reprise a aussi été essayée hors tests avec un fichier aléatoire de 200 Mo et un serveur HTTP local : processus tué par `SIGKILL` à 60 Mo puis relancé, trois coupures successives, pause de quatre secondes. L’empreinte finale était identique dans les trois cas. **Aucun IPSW réel ni appareil n’a été utilisé.** Le contrôle d’une vraie sauvegarde iOS reste à valider.

## Build 48 — corrections de l’audit et signalement GitHub

Un audit complet (restauration, sauvegarde, vérification, firmware, interface) a confirmé 28 défauts distincts, tous corrigés. Les principaux :

- sauvegarde chiffrée impossible sur un appareil dont le chiffrement n’avait jamais été configuré (réponse vide de `WillEncrypt`) ; nouveau mot de passe ignoré en silence quand un autre est déjà actif ; progression qui suivait un lot au lieu de l’ensemble ; sauvegarde masquée par un `Info.plist` de plus de 16 Mio ;
- apparence, sens de lecture et commandes du menu figés à leur état du lancement ;
- lecture USB possible d’un appareil en cours d’écriture ; mise à jour vers un ancien build acceptée entre « 26 » et « 26.0 » ; interrogation d’un verrou capable de faire échouer un worker au démarrage ;
- téléchargement perdu sans avertissement à la fermeture, veille du Mac pendant le transfert, espace du disque interne non vérifié ;
- fiche de l’appareil vide pendant un téléchargement, aide à la connexion masquée après une ancienne réussite.

Une liaison perdue pendant l’envoi du système a maintenant sa propre explication. L’écran Rapport d’incident peut ouvrir un ticket GitHub prérempli ; l’adresse est limitée à 6 000 octets, car GitHub renvoie une erreur vers 7 000.

Validation locale du 25 décembre 2026 : **192 tests du cœur réussis**, dont 23 nouveaux ; helper de restauration inerte, dépendances, marque, signature stricte et tests de firmware sur le bundle réussis. Contrôle à l’écran en mode aperçu : Sombre, Clair et Système changés à chaud, arabe de droite à gauche, écran de signalement. **Aucun appareil réel n’a été utilisé** : la sauvegarde chiffrée, la restauration et la détection pendant une écriture restent à valider sur un iPhone.

## Préversion publiée — build 47

La [préversion v0.2.0-beta.7](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.7), publiée le 2 décembre 2026, distribue le DMG arm64 du build 47 et son fichier SHA-256. Le tag cible `058b4601a514919fd2563c654ac11145a0a4be96`. Le [workflow macOS 46919017533](https://github.com/byalmaz/iTelier/actions/runs/46919017533) a réussi les 169 tests XCTest, le helper inerte, l’intégrité des dépendances, la compilation, les tests de firmware de composant sur le bundle final, puis la création du ZIP et du DMG déposés en artifact.

Le DMG fait **98 430 640 octets**, avec l’empreinte `58296a0ead10ce897eaa51ca9dc95239a8624da6f3156cd5d7b7c5cadc9b1ae7`, identique à l’empreinte calculée par GitHub pour l’asset publié ; le lien public répond HTTP 200. Le bundle et le DMG ont été construits depuis un worktree propre du commit, sans les modifications locales non commitées.

## Build 47 — dix langues, Personnalisation et iPhone Duo

L’interface existe en dix langues : français (source), anglais, chinois simplifié, hindi, espagnol, arabe, bengali, portugais du Brésil, russe et indonésien. Chaque table est indexée par le texte source français ; une chaîne absente s’affiche en anglais. L’arabe passe l’interface de droite à gauche, dates et nombres gardent les chiffres latins, et les petits titres ne sont plus espacés en arabe, hindi, bengali et chinois, où l’espacement détachait les lettres. Les phrases comptées passent par `AppLocalization.counted` : la ligne de comparaison de la Vérification injectait des mots français, y compris en anglais. Les traductions ont été produites par IA, une langue par agent, puis validées automatiquement (arguments, espaces de début et de fin, sauts de ligne) ; une relecture par des locuteurs natifs reste à faire.

La carte Personnalisation présente le thème en vignettes (Sombre, Clair, Système) et les langues par leur nom natif, avec leur nom traduit dessous. La visite guidée affiche un globe à côté du choix de langue ; les liens d’aide Apple s’ouvrent dans la langue choisie ; les libellés longs de la barre latérale passent sur deux lignes.

iPhone Duo (iPhone19,4, V68AP), lu en lecture seule sur l’appareil branché : nom « iPhone Duo » quand macOS n’annonce que « iPhone », caméras `AppleCamera` dont la seconde caméra avant, seconde dalle et seconde vitre, capteur Touch ID (`AppleMesaSEPDriver`) et test guidé Touch ID sans composant Face ID, deux batteries (103 %, 23 cycles) et « Batterie en charge » Oui au lieu de 1.

Validation locale du 2 décembre : **169 tests du cœur réussis** dans un worktree propre, dont sept de traduction et six pour l’iPhone Duo. Helper de restauration inerte, intégrité des dépendances, contrôle de la marque (sources et bundle) et tests de firmware de composant sur le bundle final réussis. Rendus hors écran de la carte, de la visite guidée et de la fenêtre principale en mode aperçu, avec un dossier personnel isolé par `CFFIXED_USER_HOME`, en arabe, russe, hindi, chinois, bengali et espagnol, en clair et en sombre. Aucune restauration ni sauvegarde n’a été lancée.

## Préversion publiée — build 46

La [préversion v0.2.0-beta.6](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.6), publiée le 2 décembre 2026, distribue le DMG arm64 du build 46 et son fichier SHA-256. Le tag cible `9db5ed2bef9ed6899c987cd199ca31a4174c02be`. Le [workflow macOS 46899469586](https://github.com/byalmaz/iTelier/actions/runs/46899469586) a réussi les 156 tests XCTest, le helper inerte, l’intégrité des dépendances, la compilation, les tests de firmware de composant sur le bundle final, puis la création du ZIP et du DMG déposés en artifact.

Le DMG fait **97 669 608 octets**, avec l’empreinte `e3187ec4103d12ad1b73a7d5ac1596ae1838caaf32b80ae6cd70e49feb793332`, identique à l’empreinte calculée par GitHub pour l’asset publié ; le lien public répond HTTP 200. Le bundle et le DMG ont été construits depuis un worktree propre du commit, sans les modifications locales non commitées.

## Build 46 — santé de la batterie

La fiche **Informations de l’appareil** affiche la capacité maximale de la batterie dans un anneau, avec une appréciation fondée sur le seuil de 80 % retenu par Apple (Normale ou Dégradée), les cycles et le niveau de charge. Les détails GasGauge et AppleSmartBattery sont lus à l’ouverture de la fiche.

La Vérification annonçait 2 % sur un iPhone de test dont GasGauge renvoie `FullChargeCapacity` = 100, un pourcentage : la recherche par clé parcourait GasGauge avant le registre et divisait cette valeur par `DesignCapacity` en mAh. Elle utilise maintenant `BatteryMetrics`, comme la fenêtre Batterie : capacité nominale / capacité de conception, lues dans la même source et arrondies à l’entier inférieur partout. Lecture seule sur l’iPhone de test (390 cycles) : 3 639 mAh nominaux sur 3 945 mAh de conception, soit 92 %, la valeur affichée par 3uTools ; la capacité brute de 3 668 mAh aurait donné 93 %.

Validation locale du 2 décembre : **156 tests du cœur réussis** dans un worktree propre, dont deux nouveaux construits sur ces valeurs ; l’ancien code reproduit « 2 % · attention ». Helper de restauration inerte, intégrité des dépendances, contrôle de la marque (sources et bundle) et tests de firmware de composant sur le bundle final réussis. Rendu de la carte en clair et en sombre vérifié hors écran. Aucune restauration ni sauvegarde n’a été lancée.

## Préversion publiée — build 45

La [préversion v0.2.0-beta.5](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.5), publiée le 8 octobre 2026, distribue le DMG arm64 du build 45 et son fichier SHA-256. Le tag cible `c2a1aed72e1043674484e1bdd173dbfcaeebbcad`. Le [workflow macOS 37829969367](https://github.com/byalmaz/iTelier/actions/runs/37829969367) a réussi les 154 tests XCTest, le helper inerte, les six tests d’intégrité des dépendances, la compilation et les trois nouveaux tests de firmware de composant sur le bundle final, puis la création du ZIP et du DMG déposés en artifact.

Le DMG fait **97 634 275 octets**, avec l’empreinte `7972f69b76389a4a3bb192a97b3829bc86f9012bc86ae345fd11baeed7495704`, identique aux valeurs locale, serveur et téléchargement public. Le DMG et son checksum téléchargés sans authentification renvoient HTTP 200. Le contrôle en lecture seule confirme 97 fichiers et 36 dossiers avec contenus et permissions identiques au bundle, version 0.2.0/build 45, signature stricte valide, lien Applications correct, révisions libtatsu et idevicerestore attendues. L’image est démontée après contrôle. Le ZIP passe le CRC, la comparaison du contenu et des permissions, avec 132 métadonnées AppleDouble valides. Les recettes embarquées sont identiques aux scripts du dépôt.

Les commits utilisent l’identité byalmaz ; les fichiers vidéo privés restent exclus. Cette publication ne constitue pas une validation de restauration sur appareil physique.

## Build 45 — firmware Yonkers et conservation des données

Les journaux locaux du 1er et du 8 octobre montrent le même échec après l’écriture du système : le ticket Yonkers n’est pas obtenu, puis l’installation du firmware de composant échoue. Les deux essais utilisent la variante Developer Upgrade, sans effacement, et un IPSW de la même version et du même build que le système installé. Le correctif du build 36 supprimait le faux succès ; il ne changeait pas le moteur responsable de cet échec.

Le manifeste de l’IPSW récent contient `Yonkers,SepObject` avant les seize variantes `Yonkers,SysTopPatch`. La bibliothèque libtatsu 1.0.5 accepte le premier préfixe `Yonkers,` et sélectionne donc SepObject, qui n’a aucun filtre de production ni de révision. Le [correctif amont de sélection](https://github.com/libimobiledevice/libtatsu/commit/cdbca263fa480b118bd458e32c6eeddafd48e35d) exige SysTopPatch. Les sources officielles non modifiées de libtatsu sont désormais épinglées au commit `e7d6ad13ef928aa609d0ccdfc586f7d6e8e049bf`. Le moteur idevicerestore est épinglé au commit `4b3e847e1d9a1210049a9e3f1d1caa38650c6617`, qui inclut le [routage YonkersIR1 corrigé](https://github.com/libimobiledevice/idevicerestore/commit/4b3e847e1d9a1210049a9e3f1d1caa38650c6617). Les archives et les binaires de compilation sont vérifiés ; un runtime ancien ou ambigu est refusé avant de compiler l’app. L’ABI, les licences, les sources et les recettes de compilation sont conservées dans le bundle.

Validation locale du 8 octobre : **154 tests du cœur réussis**, helper de restauration inerte et six tests d’intégrité des dépendances réussis. Le nouveau harnais charge la vraie bibliothèque libtatsu du bundle dans une copie privée : l’ancienne version choisit SepObject et échoue aux quatre cas de sélection, la nouvelle passe ces cas, dont l’absence de variante compatible. Un second harnais compile le bloc de décision amont réel avec des handlers inertes et vérifie cinq routages, dont YonkersIR1 vers le handler générique. Les trois tests du runtime passent avec le bundle corrigé et sont ajoutés à la CI. Build 45 release arm64 compilé, signature stricte et marque vérifiées dans ses 97 fichiers.

Un échec de firmware de composant reçoit maintenant une explication française/anglaise qui conseille de vérifier l’écran, puis **Finder → Mettre à jour** si l’appareil reste sur le logo Apple. Le message ne recommande plus de répéter la même restauration et ne confond pas cet échec avec l’arrêt de signature d’une version d’iOS.

Le défaut de sélection est reproduit ; les journaux ne contiennent pas la requête TSS complète et ne permettent pas de reconstituer la réponse exacte d’Apple. Aucune restauration physique ni commande USB n’a été exécutée pour ces vérifications. Le correctif du code et ses régressions ne constituent pas une confirmation du démarrage réel d’un appareil après restauration.

## Préversion publiée — build 44

La [préversion v0.2.0-beta.4](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.4), publiée le 8 octobre 2026, distribue le correctif de la case de conservation des données dans un DMG arm64 et son fichier SHA-256. Le tag cible `fe1597a4fb6a2dbe187662cd1c8709c514f9c2d4`. Le [workflow macOS 37813919604](https://github.com/byalmaz/iTelier/actions/runs/37813919604) a réussi : 153 tests XCTest sans échec, helper inerte, six tests d’intégrité des dépendances, compilation du bundle, vérification de la marque et création du ZIP et du DMG déposés en artifact.

Le DMG public fait **97 505 253 octets**, avec l’empreinte `d51df9287aab18e2b80eb5f35005e645453ef6abd51432ded382edec57b94c65`, identique à celle calculée par GitHub. Son téléchargement anonyme et celui de `SHA256SUMS.txt` renvoient HTTP 200 ; la taille et l’empreinte téléchargées sont vérifiées. Monté en lecture seule, le DMG contient les 93 fichiers et 37 dossiers du bundle, avec contenus et permissions identiques, la version 0.2.0/build 44 et une signature stricte valide. Le lien Applications est correct et l’image est démontée après contrôle. Le fichier d’icône du volume est présent ; le bit Custom Icon reste absent comme au build 43. Le ZIP local passe le contrôle CRC et la comparaison de contenu et de permissions, avec 129 métadonnées AppleDouble valides.

Les commits utilisent l’identité byalmaz et les fichiers vidéo privés restent exclus. Aucune commande USB ni restauration physique n’a été exécutée pour ce correctif ; les limites de la validation sur appareils fictifs restent applicables.

## Build 44 — choix explicite de conservation

La case **Conserver les données de l’appareil** revient en tête des options de restauration. Cochée, elle sélectionne la mise à jour qui tente de préserver les données ; décochée, elle sélectionne l’effacement. Le texte et la dernière confirmation suivent ce choix. Le sélecteur introduit au build 43 avait rendu cette option moins identifiable. Le moteur, les contrôles de version, la déclaration en récupération/DFU et les confirmations de perte de données ne sont pas modifiés.

Validation locale du 8 octobre 2026 : rendu du composant SwiftUI réel en français/anglais et en clair/sombre, avec la case cochée et décochée. Sa présence est relue en mode normal, récupération et DFU, ainsi que sans appareil connecté. Le harnais isolé valide encore les accords propres à la cible, la confirmation figée, l’invalidation après changement d’identité/mode et le refus des versions antérieures, sans commande USB. Build 44 release arm64 compilé, signature stricte et marque du bundle vérifiées. Les traductions existantes sont réutilisées ; aucun changement du cœur ni nouveau test miroir de l’interface.

## Préversion publiée — build 43

La [préversion v0.2.0-beta.3](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.3), publiée le 8 octobre 2026, distribue le DMG arm64 du build 43 et son fichier SHA-256. Le tag cible `a429df4075b150bd33b2772e28955f16adf4f1a8`. Le [workflow macOS 37805285929](https://github.com/byalmaz/iTelier/actions/runs/37805285929) a réussi : 153 tests XCTest sans échec, helper inerte, six tests d’intégrité des dépendances, bundle release, vérification de la marque et création du ZIP et du DMG déposés en artifact.

Le DMG publié fait **97 497 767 octets**, avec l’empreinte `1dcc94afe4293169ed6537808acebda6ecaebdd9f3a17443ca72a3f5793c3c0f`, identique à celle calculée par GitHub. Son téléchargement public sans authentification et celui de `SHA256SUMS.txt` renvoient HTTP 200 ; la taille et l’empreinte du fichier téléchargé sont vérifiées. Monté en lecture seule, le DMG contient les 93 fichiers et 37 dossiers du bundle avec contenus et permissions identiques, la version 43 et une signature stricte valide. Le lien Applications est correct et l’image est démontée après contrôle. Le fichier d’icône du volume est présent, mais son bit Custom Icon n’est pas activé ; ce détail cosmétique ne modifie pas le bundle. Le ZIP local passe son contrôle CRC ; ses fichiers et dossiers correspondent au bundle, avec 129 entrées AppleDouble de métadonnées macOS valides.

Les commits utilisent l’identité GitHub byalmaz. Les fichiers vidéo privés restent hors Git et hors distribution. Cette publication n’ajoute aucune validation de restauration sur appareil physique ; les limites des essais locaux ci-dessous restent applicables.

## Build 43 — erreurs compréhensibles et mise à jour en récupération/DFU

Les alertes affichent désormais un titre court, une explication et une prochaine étape selon le problème rencontré. La sortie brute du moteur reste dans le journal technique local, accessible volontairement. Elle n’apparaît plus dans l’alerte, les activités, les erreurs du catalogue ni celles des fiches appareil. Le rapport d’incident conserve une catégorie contrôlée et le code d’erreur, sans journal, chemin privé ou identifiant d’appareil. Un échec de validation réseau auprès d’Apple reste distinct d’un refus explicite de signature.

Les options distinguent **Mettre à jour** et **Restaurer**. La conservation des données ne demande plus de revenir au mode normal lorsqu’une cible est en récupération ou en DFU. Elle exige la version et le build installés avant le problème, indiqués et confirmés par l’utilisateur. Cette déclaration est liée à l’ECID, au modèle et à la carte de l’appareil, affichée comme telle dans la confirmation et invalidée lors d’un changement de cible ou de mode. Toute édition révoque les accords précédents. Une lecture normale fraîche reste prioritaire ; le précontrôle répète les validations avant lancement et bloque les versions antérieures. L’identité de mise à jour exacte est imposée au moteur, sans relance automatique avec effacement. Le mode Restaurer conserve sa confirmation explicite de perte de données.

Validation locale du 8 octobre 2026 : **153 tests du cœur réussis**, dont seize tests de messages, confidentialité, traduction et priorités, et neuf tests de conservation en récupération/DFU. Le helper passe ses tests avec un moteur inerte : concurrence, cibles et journaux isolés, rejeu, IPSW modifié, fausse réussite et survie du suivi à la fermeture du parent. Un harnais SwiftUI isolé vérifie la disponibilité des deux opérations, les accords, la confirmation immuable, l’invalidation après édition/changement d’identité/mode, le refus d’un retour en arrière et l’absence de journal privé dans le rapport. Les options sont rendues en français/anglais et en clair/sombre ; la confirmation et le choix avec effacement sont relus visuellement. Le contrôle natif direct de l’alerte est resté limité par deux expirations de l’outil d’accès à l’interface ; ses textes et leur transmission sont vérifiés par le harnais, sans affirmer un contrôle visuel complet de cette alerte.

Bundle release arm64 build 43 compilé, signature stricte valide et marque vérifiée dans les sources et les 93 fichiers du bundle. Aucune commande USB, sauvegarde ou restauration sur appareil réel, aucun commit ni publication GitHub. La version déclarée ne peut pas être vérifiée sur l’appareil dans ces modes : une saisie incorrecte peut compromettre les données, et aucun résultat matériel de récupération ou de DFU n’est garanti par ces simulations.

## Build 42 — bouton de sauvegarde stable

« Sauvegarder maintenant » ne se désactive plus à chaque actualisation automatique. Un clic pendant la découverte réserve la demande, attend sa fin et vérifie de nouveau l’identifiant, l’ECID, le modèle et le mode avant de démarrer. Les autres opérations restent bloquées pendant cette attente. Le statut de chiffrement connu est conservé pendant sa relecture et invalidé dès que la cible change ; la zone de statut garde sa hauteur et les deux champs de mot de passe apparaissent ensemble.

Validation locale du 7 octobre 2026 : harnais SwiftUI isolé avec lectures et lancement remplacés par des fonctions inertes. Il vérifie le lancement unique après attente, le refus après changement de cible ou déconnexion, l’exclusion des autres opérations, les lectures sérialisées et le traitement des annulations, échecs et résultats périmés. En français/anglais et en clair/sombre, les cartes gardent la même hauteur pendant la lecture et à la saisie du premier caractère ; les rendus PNG sont identiques avant et pendant l’actualisation automatique. Compilation release arm64 et signature stricte du build 42 réussies. Aucune commande sur un appareil réel, aucun commit ni publication GitHub.

## Build 41 — copie compacte dans la barre latérale

Le bouton de copie du numéro de série affiche uniquement le symbole, dans une zone de 26 × 26 points. La coche de confirmation, le symbole d’échec, l’aide au survol et le libellé d’accessibilité restent disponibles. Les autres usages du composant gardent leur texte.

Validation locale du 7 octobre 2026 : compilation release arm64 et signature stricte du bundle réussies ; rendu du composant réel vérifié en clair et sombre, avec comparaison de l’affichage compact et de l’affichage habituel. Aucune commande sur un appareil réel, aucun commit ni publication GitHub pour cette retouche.

## Build 40 — restaurations simultanées

Chaque appareil conserve une confirmation, un firmware, un mode, un suivi et un journal indépendants. Une seconde restauration peut démarrer sans attendre la première ; une cible déjà active est bloquée. Les échecs restent à vérifier par appareil, même après relance, et ne bloquent pas une autre cible identifiée. Les sauvegardes restent exclues pendant l’écriture IPSW. L’app ne propose pas de pause du moteur.

Validation du 4 octobre 2026 : **128 tests du cœur réussis**, dont six tests dédiés aux verrous, à la normalisation des ECID, aux identités/modes persistés, à l’inventaire de récupération et à l’absence de données privées dans les rapports. Le test du helper inerte fait réellement chevaucher deux processus avec des ECID et modes différents ; il vérifie leurs journaux isolés, le refus d’une seconde écriture sur la même cible et la poursuite de l’autre session lorsqu’un appareil échoue. Les contrôles de requête à usage unique, de SHA-256, de fausse réussite moteur et de survie à la fermeture/SIGKILL du processus parent restent validés.

Un contrôle SwiftUI isolé, avec suivis et verrous temporaires et sans découverte USB, vérifie la reprise de deux sessions, la préparation/confirmation d’un troisième appareil, les choix immuables de chaque cible, les états du Dock, le maintien de l’opération restante après une fin et le blocage d’un seul appareil après échec. Les cartes sont rendues en français/anglais et en clair/sombre. Ces simulations ne confirment pas une restauration matérielle simultanée : aucune restauration réelle n’a été exécutée par l’agent.

Bundle release arm64 build 40 compilé et signé ; contrôle de la marque réussi sur les sources et le bundle. Le DMG est monté en lecture seule : ses 93 fichiers/liens et leurs permissions sont identiques au bundle, sa signature stricte est valide et le raccourci Applications est correct. L’image est démontée après contrôle. Le ZIP passe son contrôle CRC et la même comparaison de contenu et de permissions.

La [préversion v0.2.0-beta.2](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.2) distribue le DMG et son fichier SHA-256. Le tag cible `d54d21b7768b210f5b6268a0ee5c1174a21d9db5` ; le [workflow macOS 37158208284](https://github.com/byalmaz/iTelier/actions/runs/37158208284) a réussi les tests, la fabrication du bundle, du ZIP et du DMG, puis leur dépôt en artifact. Les assets de la Release sont publics ; tailles et empreintes serveur/local identiques, téléchargement anonyme HTTP 200 et checksum téléchargé contrôlés.

## Première préversion publiée — build 39

La [préversion v0.2.0-beta.1](https://github.com/byalmaz/iTelier/releases/tag/v0.2.0-beta.1), publiée le 3 octobre 2026, contient le DMG arm64 du build 39 et son fichier SHA-256. Le tag cible le commit `91bd8c643f5ebe10971a52af04121dd8a7520041`, dont le workflow macOS a réussi. Les deux assets sont publics ; la taille et l’empreinte calculée par GitHub correspondent aux fichiers locaux. Le DMG a été monté en lecture seule : les 93 fichiers/liens et leurs permissions sont identiques au bundle signé, le raccourci Applications est correct et l’image a été démontée après contrôle.

Cette publication ne modifie pas le code applicatif et n’ajoute aucune validation sur appareil physique. Le bundle reste signé ad hoc et non notarié.

## Build 39 — renommage complet et migration

Les dossiers, modules SwiftPM, helpers, ressources, identifiant du bundle (`com.itelier.app`), variables d’environnement et documentation portent désormais le nom iTelier. Les ressources des fonds d’écran sont sous `Sources/iTelier/Resources/Wallpapers`. Le script d’assemblage choisit uniquement le bundle de ressources actuel, même si un ancien cache SwiftPM existe.

La migration conserve les préférences, sauvegardes, références et téléchargements. Elle refuse les conflits de dossiers, les liens symboliques et les opérations encore actives ; elle conserve le choix actuel d’une préférence déjà renseignée. Les chemins des préférences et requêtes archivées sont adaptés, les sauvegardes incomplètes restent identifiées et les rapports des versions précédentes restent importables. La migration démarre après l’ouverture de la fenêtre, sans bloquer son thread principal. Elle ne parcourt ni tout Téléchargements ni le contenu des sauvegardes.

Validation locale : **122 tests du cœur réussis**, dont sept tests de migration et deux tests d’import des noms historiques. Le helper de restauration passe ses tests avec un moteur inerte et les six tests d’intégrité des dépendances réussissent. `scripts/check-branding.py` vérifie les noms et contenus des fichiers livrés ; GitHub Actions l’exécute sur les sources et le bundle. Les anciennes réservations privées, exclues de Git et des distributions, restent intactes.

Bundle release arm64 build 39 compilé et signé, sans occurrence de l’ancienne marque dans ses 93 fichiers. ZIP vérifié par CRC et comparaison de contenu ; DMG monté en lecture seule avec 93 fichiers/liens et permissions identiques au bundle, signature stricte valide, raccourci Applications et icône de volume présents. Contrôle natif dans une copie identique : fenêtre iTelier en français, chemin de sauvegarde sous `Application Support/iTelier`, chiffrement conservé sur OFF. Le dossier historique de données locales a été déplacé ; aucune commande de sauvegarde ou restauration réelle lancée.

## DMG d’installation — build 38

`scripts/build-dmg.sh` crée une image HFS+ compressée en lecture seule depuis le bundle existant, avec un raccourci vers Applications et l’icône de volume de l’app. Le script refuse un bundle dont la signature stricte échoue, travaille dans un dossier temporaire et ne remplace l’image finale qu’après vérification de son intégrité. GitHub Actions produit désormais le ZIP et le DMG dans le même artifact, sans publier de Release automatiquement.

Validation locale arm64 : image 0.2.0 build 38 créée, somme de contrôle vérifiée, puis montée en lecture seule sans ouvrir l’app. Signature `codesign --verify --deep --strict` valide ; **93 fichiers et liens du bundle identiques**, y compris leurs permissions ; raccourci `/Applications`, version et icône de volume vérifiés. Image démontée après contrôle. Aucun changement de code applicatif ni commande sur un appareil.

## Première exécution GitHub Actions — compatibilité XCTest

Le champ de fixture `hash`, de type String, entrait en conflit avec la propriété `NSObject.hash` héritée par le véritable XCTestCase. La compilation `swift test` sur GitHub échouait avant d’exécuter les tests. Le champ s’appelle désormais `firmwareHash`. Le substitut utilisé par `test-core.sh` hérite lui aussi de NSObject pour détecter ce type de conflit sur les installations sans XCTest.

Validation locale après correction : **115 tests réussis**, sans appareil, avec le substitut héritant de NSObject. Sur GitHub, le [run 37013333359](https://github.com/byalmaz/iTelier/actions/runs/37013333359) a ensuite réussi `swift test` et le test du helper inerte ; il s’est arrêté à la préparation des dépendances.

## GitHub Actions — dépendances Sonoma épinglées

La préparation interrogeait les formules Homebrew courantes, dont certains paquets Sonoma ne sont plus proposés. `brew fetch` ne fournissait pas les archives et le script essayait d’ouvrir un chemin vide. Le manifeste `scripts/runtime-bottles.json` épingle désormais les références, tailles et SHA-256 des paquets officiels Sonoma pour Apple Silicon et Intel. Le téléchargement passe directement par le registre public Homebrew, sans installation de Homebrew. La taille et l’empreinte sont vérifiées avant extraction ; les protections contre les chemins et liens sortant de l’archive restent actives. Les sources amont et leurs licences restent récupérées depuis les formules incluses dans chaque paquet.

Validation locale : **24 paquets officiels téléchargés et vérifiés**, douze par architecture ; **six tests d’intégrité réussis**, dont cache corrompu, taille incorrecte, interruption réseau et lien symbolique. Préparation complète des sources et compilation du moteur arm64 réussies dans un dossier temporaire isolé, sans Homebrew ni commande sur un appareil. Les versions Intel OpenSSL 3.6.3 et lz4 1.10.0 (rebuild 1) sont distinctes des versions arm64 ; le téléchargement Intel est vérifié, sa compilation complète reste à valider sur un Mac Intel. Le workflow exécute également les six tests sans accès réseau.

## Build 38 — boutons d’information de la vue d’ensemble

Les icônes **i** des cartes Restaurer et Vérifier sont désormais des boutons avec une zone de clic de 28 points, un libellé d’accessibilité distinct et une aide intégrée à la fenêtre. L’aide reste disponible sans appareil connecté et se ferme avec **X**, **Compris** ou la commande d’annulation. Les textes sont traduits en anglais. Les descriptions des cartes gardent leur hauteur complète pour éviter une troncature.

Compilation release arm64 réussie et signature stricte vérifiée. Contrôle natif en français, apparence claire et sans appareil : ouverture des deux aides, fermeture par X et Compris, retour à la vue d’ensemble et descriptions entièrement lisibles. Couverture des traductions et absence de doublons vérifiées. Archive contrôlée : CRC, version 38, permissions exécutables et identité du binaire. Aucun test de sauvegarde ou de restauration réelle ; la logique du cœur est inchangée.

## Build 37 — choix du chiffrement mémorisé

Le bouton **Chiffrer la sauvegarde** utilise une préférence persistante, avec **OFF** comme choix initial. La navigation et la relance ne réactivent plus le choix automatiquement. Seule cette préférence est enregistrée ; les mots de passe restent temporaires. Le chiffrement déjà actif sur l’appareil n’est pas désactivé par ce bouton.

Compilation release réussie et signature stricte vérifiée. Contrôle natif sans appareil connecté : choix initial OFF, passage ON puis navigation conservant ON, retour OFF, fermeture complète et relance conservant OFF. Le build 37 est laissé ouvert sur Sauvegardes avec OFF. Archive reconstruite et identité du binaire, métadonnées et CRC vérifiées. Aucune sauvegarde ni commande de modification du chiffrement sur un appareil.

## Build 36 — iTelier et résultat réel de la restauration

Le nom visible devient **iTelier** dans ce build : produit SwiftPM, bundle, exécutable, menus et textes français/anglais, exports, documentation de lancement et archive CI. À cette étape, les identifiants internes et dossiers historiques étaient encore conservés. Leur migration complète est ajoutée au build 39. Les rapports de schéma 2/3 des versions précédentes restent acceptés avec les mêmes contrôles d’identité et de masquage.

Le journal de l’incident signalé contenait `Unable to fetch Yonkers ticket`, `Unable to successfully restore device`, puis `DONE`, avec un code de sortie 0. Ce résultat était présenté à tort comme une réussite. Le suivi exige désormais le message terminal de l’appareil `Status: Restore Finished`, un code 0 et aucune erreur fatale. `DONE` ou une progression de 100 % ne suffisent plus. Le verdict persiste même lorsque les dernières lignes remplacent le message terminal dans le journal borné ; les anciens états sont réévalués à la lecture. Une fin confirmée s’appelle **Installation du système terminée** et rappelle que le démarrage de l’appareil peut encore continuer. Ce correctif ne résout pas l’échec de signature du composant Yonkers et ne garantit pas la récupération de l’appareil.

Une aide facultative explique les autorisations d’accessoires macOS avant restauration et renvoie vers Réglages Système et [l’aide Apple](https://support.apple.com/fr-fr/102282). L’app ne change aucun réglage de sécurité. La préparation défile en gardant les boutons accessibles ; le conseil générique de débrancher est retiré pendant la restauration et sa fin. Rendu français clair contrôlé dans un aperçu natif isolé, sans modèle d’opération USB. Couverture des nouvelles traductions et absence de doublons vérifiées ; le contrôle visuel anglais/sombre de cette aide n’a pas été terminé, car le Mac s’est verrouillé.

Validation : **115 tests du cœur réussis**, dont cinq régressions sur le résultat moteur et deux sur les trois noms de rapports. Le helper inerte passe les cas de fausse réussite exit 0, de confirmation conservée après troncature, de sortie/SIGKILL du parent, de concurrence, de rejeu et de fichier IPSW modifié. Compilation release arm64 du build 36 réussie ; bundle et archive iTelier vérifiés avec signature stricte. Aucun moteur USB réel exécuté par l’agent pour cette validation. La récupération entreprise ensuite par l’utilisateur dans le Finder reste distincte et son résultat doit être confirmé sur l’appareil.

## Build 33 — écran verrouillé et test Face ID

Le helper demande désormais `getWallpaperPreviewImage` avec `wallpaperName=lockscreen` : l’ancienne API ne lisait que le fond d’accueil et renvoyait ici un ancien fond Apple. L’aperçu personnel reçu contient déjà sa date, son heure et ses indicateurs ; ReWork n’ajoute plus d’horloge par-dessus. Une actualisation manuelle force une nouvelle lecture, les lectures automatiques restent espacées et une lecture échouée retire l’ancienne image. Si le masque de coque n’est pas disponible, l’aperçu reçu reste affiché seul. L’image reste en mémoire dans l’app, sans export ni cache persistant.

Lecture USB réelle validée sur une seule cible : PNG personnel de l’écran verrouillé reçu, puis rendu vérifié dans la carte de l’app. **Limite observée : la date et l’heure de l’aperçu SpringBoard sont figées, sans correspondre à l’heure actuelle.** `getWallpaperInfo` a été essayé en lecture seule pour obtenir le fond brut ; il renvoie sur cet appareil l’ancien fond Apple, donc n’est pas utilisé comme repli. Le service `com.apple.mobile.screenshotr` est indisponible sur cette cible (code -27) ; aucune capture ni activation du mode développeur n’a été effectuée. Aucune promesse d’écran verrouillé en direct. Les fichiers privés temporaires de vérification sont retirés après contrôle.

Vérification propose **Test Face ID** : lecture du rapport disponible ou nouveau Check, instructions de déverrouillage sur l’appareil, résultat confirmé explicitement par l’utilisateur et informations IR/projecteur lues dans le rapport. Les identifiants ne produisent jamais un verdict de fonctionnement « Normal » ; le capteur de proximité reste non évalué. La session est locale et invalidée à la déconnexion ou au changement d’identité/mode. Aucune commande ne déclenche Face ID à distance, aucune donnée biométrique recueillie et aucun résultat ajouté automatiquement au rapport.

Validation : **108 tests du cœur réussis**, dont quatre nouveaux tests de session Face ID et les deux tests Batterie ajoutés par Claude ; compilation release, signature stricte et archive du build 33 vérifiées. Contrôle natif du déroulement et du résultat sur appareil fictif, en français/clair et en anglais/sombre. Langue française et apparence claire initiales rétablies, aperçu quitté et app laissée sur l’appareil connecté. Aucun déverrouillage réel confirmé par l’agent, aucune sauvegarde ni restauration réelle. Le build inclut les évolutions Batterie de Claude après libération de ses réservations.

Protocole de lecture : [implémentation SpringBoard de pymobiledevice3](https://raw.githubusercontent.com/doronz88/pymobiledevice3/master/pymobiledevice3/services/springboard.py) et [aperçu verrouillé dans idevice](https://docs.rs/idevice/latest/src/idevice/services/springboardservices.rs.html).

## Build 32 — audit des bugs

- Catalogue : changer de famille annule la sélection incompatible et son chargement ; le firmware affiché et les actions correspondent à la famille choisie. Les filtres Toutes/Publiques/Bêtas utilisent des valeurs stables lors d’un changement de langue. Les titres de bêtas en mémoire sont traduits à l’affichage ; les cartes IPSW indiquent le bon système, dont visionOS.
- Téléchargements : l’empreinte SHA-1 est vérifiée lorsque SHA-256 est absent ; sans empreinte publiée, tous les membres ZIP sont contrôlés avant publication du fichier. Une archive corrompue reste refusée même si son manifeste est lisible. L’annulation dispose d’un état indépendant du texte traduit, y compris dans le Dock.
- Sauvegardes : une modification du dossier ou des imports pendant une lecture relance le scan sur les bonnes sources. Une session illisible ne masque pas les autres sauvegardes ; une bibliothèque inaccessible continue de produire une erreur. Les indications de chiffrement et de cible suivent la langue choisie.

Validation automatique : 102 tests du cœur réussis, dont douze nouveaux cas avec transport URLProtocol, archives ZIP réelles, permissions de dossiers et titres traduits ; helper de restauration validé avec un moteur inerte. Compilation release réussie. Aucun moteur USB réel n’est lancé par ces tests. Le bug de changement iPhone → Vision Pro a été reproduit dans le build 31 avant correction.

Validation dans l’app : iPhone sélectionné puis changement vers iPad/Vision Pro vide les versions et désactive Télécharger ; sélectionner Vision Pro charge visionOS et propose Apple Configurator. Les filtres Public/Betas fonctionnent en anglais. Des versions chargées en anglais repassent en français sans actualisation du catalogue. Langue française et apparence claire initiales rétablies ; aucune sauvegarde ni restauration réelle lancée.

## Build 24 — réutilisation des IPSW après relance

Avant tout téléchargement ou préparation depuis le catalogue, FirmwareLibrary recherche les fichiers IPSW complets dans le dossier configuré. Elle compare taille, version, build et modèle, puis l’empreinte SHA-256 ou SHA-1 publiée. Sans empreinte, elle contrôle tous les membres ZIP. L’identité du fichier est recontrôlée après lecture. Les noms modifiés et doublons sont acceptés si le contenu correspond ; les fichiers partiels, liens symboliques, fichiers endommagés et incompatibles sont ignorés sans suppression. La recherche est annulable et ne dépend d’aucune mémoire de session.

Les 70 tests du cœur réussissent, dont quatre nouveaux scénarios couvrant redécouverte, noms différents, métadonnées et empreintes incorrectes, CRC d’un membre endommagé malgré un manifeste valide, liens, fichiers partiels et annulation. Compilation release et signature stricte réussies.

Essai natif réel après fermeture et relance : sélection d’iOS 27.2 bêta 2, build 24B5089g pour iPhone17,1, puis action Restaurer dans le catalogue. L’app valide et sélectionne le fichier original de 12,37 Go, ouvre la préparation, et consigne « IPSW existant réutilisé » / « Aucun nouveau téléchargement ». Aucun troisième IPSW créé et aucune restauration lancée. L’écran Restaurer a été laissé avec le fichier original sélectionné ; les deux copies téléchargées précédemment restent intactes. Ce lancement charge également le correctif du build 23.

## Build 23 — choix du mode pendant le téléchargement

La case Conserver les données, dans Restaurer et Configuration, utilise désormais une disponibilité propre au choix du mode. Elle reste modifiable pendant un téléchargement, sa pause et l’analyse de l’IPSW ; elle est verrouillée pendant une restauration ou une opération de sauvegarde. Le setter des préférences respecte cette même règle. Changer de mode réinitialise toujours les confirmations, et la compatibilité est revalidée avant le lancement.

L’état natif du build 22 a confirmé la régression : un téléchargement à 22 % rendait la case indisponible. La correction est vérifiée par compilation et lecture des gardes de lancement. Aucun essai de restauration ni interruption du téléchargement réel pour relancer l’app ; le build corrigé sera chargé au prochain lancement.

## Build 22 — carte IPSW unique et pause du téléchargement

Pendant le transfert, une seule carte présente version, progression, pourcentage et actions Pause/Reprendre/Annuler. Elle remplace la carte de sélection vide, puis passe à la vérification ; les étapes reflètent la phase en cours. La commande de restauration n’est affichée à nouveau qu’après le transfert et sa validation. La pause conserve la tâche URLSession et son fichier partiel dans la session ouverte ; elle ne constitue pas une reprise après fermeture de l’app.

Les 66 tests du cœur réussissent. Trois nouveaux tests couvrent la suspension/reprise de la même tâche sans suspension imbriquée, une pause avant démarrage suivie d’une reprise avec validation du contenu et du SHA-256, et l’annulation en pause avec suppression des fichiers temporaires. Le réseau est remplacé par URLProtocol, avec le véritable téléchargement et les délégués URLSession. Une pause longue sur le CDN Apple n’a pas été éprouvée.

Compilation release réussie. Le composant natif partagé a été inspecté dans une app d’aperçu indépendante, sans appareil ni transfert : états téléchargement et vérification, puis clic Pause/Reprendre avec conservation des valeurs affichées. Le téléchargement réel déjà lancé dans le build précédent a été laissé intact jusqu’à son terme. L’app principale n’a pas été redémarrée ensuite, car l’IPSW est sélectionné et l’utilisateur a déjà rempli ses prérequis de restauration ; le build 22 sera chargé à la prochaine ouverture.

## Build 21 — préférence de conservation des données

Configuration propose un mode de restauration par défaut mémorisé dans les préférences. Sa modification applique le mode à la session courante et réinitialise les confirmations existantes. Les changements effectués dans Restaurer restent propres à la session. Au démarrage, la préférence est chargée avant le suivi éventuel d’une opération interrompue, qui garde son propre mode.

Compilation release réussie. Essais natifs : décocher la préférence décoche l’option dans Restaurer ; après fermeture et relance, la case reste décochée. La préférence initiale de conservation a été rétablie après cet essai. Aucun firmware sélectionné, aucune sauvegarde ni restauration lancée.

## Build 20 — actualisation dans Configuration

Le bouton Actualiser revérifie les outils et lance la détection USB, ou attend la détection automatique déjà en cours. Il affiche une progression puis un résultat horodaté avec le nombre d’outils et l’état de connexion. En aperçu, il explique que la détection nécessite de quitter ce mode ; pendant une opération, il est désactivé.

Compilation release réussie. Dans l’app relancée, clic natif sur Actualiser : affichage de « 6/6 outils disponibles. 1 appareil détecté. » avec l’heure. La confirmation sous le bouton est lisible dans la configuration. Vérification limitée à la détection en lecture seule, sans sauvegarde ni restauration.

## Build 19 — stabilité du Check et tuile Configuration

L’actualisation USB ne désactive plus les boutons de lancement du Check. Un clic pendant une détection réserve le Check, attend la fin de la lecture en cours puis revalide l’identité de l’appareil avant le diagnostic. La tuile Configuration reprend la zone cliquable arrondie du menu, avec une marge extérieure de 3 points et une zone de survol couvrant son intérieur.

Compilation release réussie. Après relance native, un clic dans l’espace vide à droite de Configuration ouvre les réglages. Retour au tableau de bord et actualisation manuelle effectués : le bouton Check est actif et conserve son rendu jaune. Le chemin de mise en attente est vérifié dans le code, sans simulation d’un changement physique d’appareil pendant l’attente. Aucun moteur de sauvegarde ou de restauration n’a été exécuté.

## Build 18 — fonds des versions précédentes

Sélection étendue aux fonds iOS/iPadOS 16, 17 et 18, en plus de 26 et 27. Les 63 tests du cœur réussissent, dont les cas 18.7, 17.7.2, 16.7.12 et les variantes iPad. Décodage des quatre assets HEIC vérifié. Compilation release et signature stricte réussies. Le rendu natif de l’iPhone 15 Pro de démonstration sous iOS 18.7 affiche le fond Apple iOS 18 en couleur avec la découpe caméra conservée.

## Build 16 — zone cliquable du menu

Les tuiles de navigation ont une zone arrondie continue couvrant leur intérieur, avec une marge inactive de 3 points sous le contour. Compilation release réussie. Vérification native : clic dans l’espace vide à droite de Restaurer puis de Vue d’ensemble sélectionne la rubrique ; clic dans la marge droite conserve la sélection. Aucun test d’opération USB nécessaire pour cette retouche.

## Version 0.1.9, build 15 — sauvegardes et fonds d’écran

- 63 méthodes du cœur réussies, sans échec, avec le runner autonome. Les nouveaux scénarios utilisent des métadonnées et moteurs fictifs : sauvegarde terminée, exit 0 sans confirmation de succès, cible USB différente, restauration d’une copie complète, refus du chiffrement sans mot de passe, annulation laissant une copie non restaurable, rejet de métadonnées liées par symlink, versions/familles incompatibles, mots de passe absents des arguments et rapports, interruption de restauration nécessitant une vérification.
- Le test de processus indépendant IPSW réussit après l’ajout du verrou commun aux opérations USB : sortie du parent, SIGKILL du parent, concurrence, rejeu et firmware modifié. Ce test utilise un moteur inerte et ne restaure aucun appareil.
- App compilée en release, six outils USB inclus. Page Sauvegardes inspectée visuellement sur l’app native : navigation, cartes en verre, dossier, état vide, champs et actions. Lecture réelle en USB de `WillEncrypt` réussie sur l’iPhone connecté, sans activation du chiffrement.
- Fonds embarqués iOS/iPadOS 26 et 27 : sélection automatique couverte par les tests ; masque testé avec découpe caméra et reflet extérieur ; rendu iOS 27 observé sur l’icône système de l’iPhone 16 Pro. Aucun téléchargement nécessaire à l’affichage.
- **Aucune sauvegarde ni restauration réelle n’a été exécutée sur l’iPhone.** La réussite des fixtures ne garantit pas la compatibilité de bout en bout avec toutes les versions d’iOS.


## Validation locale du 1er octobre 2026

| Vérification | Résultat et portée |
| --- | --- |
| Compilation de l’app | Bundle release `dist/iTelier.app` construit pour `arm64`. Le bundle avec outils USB embarqués demande macOS 14 ; la bibliothèque Swift seule conserve sa cible macOS 13. Cette cible est une cible de compilation, sans essai sur tous les systèmes ou architectures pris en charge. |
| Signature | Signature ad hoc et vérification stricte `codesign --verify --strict` réussies. Aucun certificat Developer ID ni notarisation. |
| Tests du cœur | Les 39 méthodes existantes ont réussi via `bash scripts/test-core.sh`, sans échec. Ce Mac dispose des Command Line Tools ; XCTest n’y est pas disponible et `swift test` n’a pas été exécuté avec succès localement. |
| Interface sombre | Tableau de bord observé dans une instance neuve du bundle : cartes, halo cyan et trois PNG transparents chargés. Après déverrouillage du Mac, les écrans natifs Check et Restaurer ont été vérifiés visuellement : table, badges et commandes d’export du Check ; prérequis et bouton Continuer désactivé en démonstration dans Restaurer. |
| Export de démonstration | Le rapport JSON démo exporté avec les identifiants masqués a été vérifié. Cela valide cet export, sans valider des mesures sur appareil physique. |
| Appareils physiques | Version 0.1.2 : détection et lecture réelles réussies sur un iPhone18,1 sous iOS 27.2. Le tableau de bord natif affiche l’appareil connecté. Les outils et leurs dylibs sont chargés depuis le bundle, sans installation Homebrew des outils. Aucune restauration physique exécutée. |
| Sources du catalogue | Documentation Swagger et réponses JSON publiques IPSW.me lues pour un iPhone et un iPad. Une requête HEAD sur une URL Apple a répondu HTTP 200 avec taille et SHA-256 concordant avec les métadonnées. Aucun IPSW de plusieurs gigaoctets n’a été téléchargé intégralement pour cet essai. |

La CI est configurée pour utiliser XCTest sur un runner macOS ; sa configuration ne constitue pas la preuve d’un run GitHub réussi. Les essais matériels et une exécution XCTest dans cet environnement restent à réaliser.

## Exécuter la suite

Avec Xcode complet et une toolchain Swift 6 ou plus récente, utiliser XCTest :

```sh
swift test
```

Certains paquets Apple Command Line Tools incluent Swift et le SDK macOS, mais omettent le module XCTest. Dans ce cas, lancer depuis le dossier du projet :

```sh
bash scripts/test-core.sh
```

Ce script compile les sources réelles de `iTelierCore` et les méthodes du fichier `Tests/iTelierCoreTests/CoreValidationTests.swift`. Il conserve les corps des tests et leurs assertions, remplace seulement les imports XCTest et ajoute des assertions compatibles ainsi qu’un point d’entrée temporaire. Il découvre chaque méthode `test…()` et refuse les signatures qu’il ne sait pas exécuter. Toute assertion échouée ou exception imprévue produit un code de sortie non nul. Swift 6 ou plus récent et Python 3 sont nécessaires ; aucun paquet ni outil iOS n’est installé.

Le dossier temporaire contient le binaire et le cache de compilation, puis est supprimé à la fin. Le runner n’a pas les fonctions avancées de XCTest, telles que les fixtures `setUp`, les expectations, les tests de performance ou la découverte de plusieurs classes. Une évolution de la suite qui utilise ces fonctions doit adapter le runner ; la CI conserve XCTest comme exécution de référence.

Les tests couvrent l’approbation liée à l’appareil et au SHA-256, les ECID décimaux et hexadécimaux, la reconnexion et les appareils ambigus, les modèles et cartes incompatibles, les identités Erase du manifeste, les chemins relatifs de composants, le SHA-256 streaming, la lecture d’une archive IPSW synthétique, la progression, les sorties de processus bornées, le timeout, l’annulation des lectures et les arguments traités littéralement. Ils distinguent une charge à 0 % d’une capacité maximale indisponible et vérifient le seuil indicatif d’attention sous 80 % avec un rapport partiel.

Les scénarios du catalogue et du téléchargement utilisent des métadonnées contrôlées et un `URLProtocol` de test qui intercepte les requêtes d’un véritable `URLSessionDownloadTask`. Un transfert de trois octets exerce la progression et le delegate ; les autres cas vérifient les erreurs HTTP, une taille ou un SHA-256 incorrect, une redirection hors Apple, l’annulation avec nettoyage du staging et la conservation d’un fichier déjà présent. Ces essais ne téléchargent pas de firmware Apple réel. Le téléchargement de fichiers de plusieurs gigaoctets, les interruptions longues et l’interaction avec les configurations réseau des utilisateurs restent à éprouver.

Ces tests n’appellent aucun outil de communication avec un appareil et ne déclenchent aucune restauration. La fixture IPSW contient un manifeste synthétique, sans firmware réel. La suite lance des outils système (`zip`, `unzip`, `printf`, `sleep`, `sh`) et des scripts de moteurs fictifs dans un dossier temporaire. Les scénarios USB et les restaurations complètes sur de vrais appareils restent à valider séparément avant une release publique.

Le test de résolution des outils vérifie la priorité du répertoire `Contents/Helpers` avec un PATH sans Homebrew, ainsi que le rejet de noms inconnus ou de chemins remontant un répertoire. Le module USB est livré avec six exécutables et onze dylibs dont tous les liens non système ont été relocalisés ; la signature stricte du bundle est vérifiée après assemblage.

## Vérifications de la version 0.1.2

- Menus natifs : « À propos de iTelier », « Masquer iTelier », « Quitter iTelier », Édition, Présentation, Fenêtre et Aide observés en français.
- AppleDB réel : 63 versions compatibles avec iPhone18,1 dont 44 bêtas/RC ; iOS 27.2 bêta 2 (24B5089g), 13 029 948 451 octets, figure dans la liste native. Versions non signées visibles par défaut.
- Panne d’une source, déduplication, association stricte au modèle, exclusion des OTA et liens non Apple, état de signature et version numérique des bêtas couverts par les tests.
- Téléchargement natif : choix d’un dossier temporaire via le panneau français, plus de 140 Mo reçus directement de updates.cdn-apple.com, progression visible, annulation volontaire et dossier de test redevenu vide. Le bouton Télécharger reste actif en aperçu. Aucun firmware de plusieurs Go téléchargé intégralement lors de cette validation.
- Case Conserver les données : cochée par défaut, textes de préparation changent avec le mode. Les tests imposent une identité Update complète et des consentements distincts, refusent les rétrogradations (y compris bêta antérieure), le mode récupération et une version inconnue. Les arguments de conservation contiennent la variante exacte et aucun `-e`.
- Moteur intégré : `idevicerestore --version` indique 1.1.0-git-60192e97 ; `--help` expose `--variant`. Exécution des commandes informatives et signature stricte réussies. Le moteur n’a reçu aucune commande de restauration.

Les deux modes de restauration, la conservation effective des données, les changements de mode USB pendant une restauration et la validation complète d’un IPSW téléchargé restent à éprouver sur un appareil de test sauvegardé avant une release publique.

Le manifeste réel de l’IPSW 27.2 bêta 2 pour iPhone18,1 a été lu par requêtes HTTP Range (57 971 octets transférés). Il contient les variantes `Developer Erase Install (IPSW)` et `Developer Upgrade Install (IPSW)` pour v53ap. Le parseur et les arguments prennent en charge cette variante Developer en plus de Customer ; un test dédié empêche une régression vers une variante d’effacement.

## Vérifications de la version 0.1.3

- Cinq tests supplémentaires vérifient la détection des sorties inattendues, le maintien du blocage après plusieurs redémarrages, son acquittement explicite, la persistance d’un incident, les permissions du journal, le rejet d’un fichier corrompu, le filtrage des champs exportés, la liste stricte d’arguments et l’exclusion mutuelle du moteur.
- `python3 scripts/test-restore-host.py` compile les sources réelles du cœur avec un point d’entrée de test dans un répertoire temporaire. Le moteur est un script inerte qui écrit deux messages et attend deux secondes. Le parent lance le helper avec la même fonction de détachement que l’app puis quitte immédiatement. Le test observe sa réussite après la sortie normale du parent et après un SIGKILL du parent, le refus d’un deuxième worker simultané, le refus de rejouer une requête et le refus d’un IPSW dont le SHA-256 a changé. Aucun outil USB n’est exécuté.
- Ces vérifications valident le suivi et la séparation des processus, pas la réussite d’une restauration iOS. La conservation réelle des données et une interruption matérielle restent hors de cette validation.

Essais natifs effectués sur le build 0.1.3 :

- La configuration affiche `Téléchargements/iTelier`, avec Modifier et Ouvrir. Le dossier a été créé au clic Télécharger et ouvert dans le Finder après annulation ; le Finder affiche zéro élément.
- Le catalogue iPhone18,1 affiche iOS 27.2 bêta 2 et les deux actions Télécharger / Restaurer. Le téléchargement démarre directement, sans sélecteur de destination ; 2 Mo étaient déjà reçus depuis Apple lors de la première observation, puis l’essai a été annulé. Aucun appareil n’était détecté pendant cet essai ; Restaurer est donc correctement désactivé.
- Le rapport s’ouvre depuis Configuration et Activité ; son export natif dans un dossier temporaire produit un JSON valide. La description saisie apparaît dans l’aperçu. Le bouton Envoyer ouvre le partage natif (Mail, Messages, etc.) ; le menu a été refermé sans transmission.
- Un SIGKILL de l’interface au repos, après annulation du téléchargement, produit au lancement suivant la bannière d’interruption et un rapport `unexpectedExit`. Une fermeture normale ultérieure ne produit pas une nouvelle alerte au redémarrage.
- Les écrans de configuration, catalogue et rapport ont été observés. Le parcours de préparation après téléchargement intégral et une restauration physique restent non validés de bout en bout.

## Vérifications de la version 0.1.4

Les 39 tests du cœur passent. Six tests supplémentaires couvrent les clés réelles de composants avec des valeurs synthétiques : provenance exacte, masquage déclaré, identifiant brut conservé entier, exclusion des séries du chargeur, distinction entre service retiré/lecture échouée/champ absent, rejet de données binaires et placeholders, contradictions entre sources, filtrage des noms de pilotes et absence d’identifiants dans les résumés d’erreur.

Des lectures USB en mode normal sur l’iPhone18,1 sous iOS 27.2 ont fourni les réponses réelles d’AppleSmartBattery, product, AppleH16CamIn et MobileGestalt. Un exécutable temporaire utilisant les sources réelles de iTelierCore a vérifié la récupération de douze identifiants : carte logique, batterie, avant, arrière, ultra grand-angle, téléobjectif, infrarouge, projecteur, LiDAR, dalle, vitre, lumière ambiante. Seuls les états et longueurs ont été imprimés. MobileGestaltDeprecated est reconnu comme non pris en charge. Les données privées restent hors du dépôt et les tests versionnés utilisent uniquement des séries synthétiques.

Le bundle 0.1.4 a reconnu l’iPhone au lancement. Lors du premier essai natif du Check, l’appareil a disparu d’USB avant la relecture initiale ; l’erreur de connexion a été affichée, sans produire de rapport vide présenté comme réussi. Cette interruption ne constitue pas une validation du parcours natif complet.

Après le rebranchement signalé par l’utilisateur, le moteur intégré `idevice_id -l`, exécuté hors du sandbox de développement, retourne encore zéro appareil (code 0). L’inventaire USB de macOS ne fournit pas non plus d’iPhone/iPad. L’app 0.1.4 reste ouverte sur Vérification, sans lancer d’opération sur l’appareil. Le parcours natif complet et l’export de ce nouveau rapport restent à vérifier lorsque la connexion est rétablie. La signature du bundle et l’intégrité de l’archive de distribution ont été vérifiées.

## Vérifications de la version 0.1.5

Les 41 tests du cœur passent. Deux nouveaux tests distinguent un iPhone d’un autre accessoire Apple dans l’inventaire USB et couvrent les états absence USB, autorisation en attente, appareil verrouillé, moteur absent, service indisponible et diagnostic inconnu, sans fuite des sorties brutes.

La détection automatique et manuelle reste active pendant un téléchargement ou l’analyse locale d’un IPSW. Elle reste suspendue pendant une restauration ou un Check pour éviter des clients USB concurrents. Un panneau de connexion commun aux pages indique désormais l’état matériel IOKit et les actions utiles ; une absence USB ne permet pas de conclure si la cause est un câble, un port ou une autorisation macOS.

Au diagnostic initial de ce build, le service macOS usbmuxd était actif, mais les inventaires IOUSBHostDevice et IOUSBDevice et les listes USB/réseau de libimobiledevice étaient vides. Le moteur Recovery ne détectait pas non plus d’appareil. Aucune réinitialisation, restauration ou modification des autorisations système n’a été exécutée.

Le bundle 0.1.5 a été relancé et son numéro de version observé dans l’interface. Sur la page Vérification, le panneau « Aucune liaison USB détectée », son explication, Réessayer et Aide Apple sont visibles. Aucun appareil n’est encore disponible pour valider une reconnexion physique. La compilation release, les 41 tests et la vérification stricte de signature réussissent.

Vérification complémentaire du build 7 : le libellé du commutateur est « Afficher les numéros de série » dans le Check et la configuration, avec la même terminologie dans l’aide d’export. Après relance, l’app a reconnu un iPhone17,1 sous iOS 27.2. Le Check natif s’est terminé avec 30 données disponibles et 9 sources consultées ; les lignes batterie, carte logique et composants ciblés affichent des valeurs lues masquées. Le parcours natif de lecture est donc désormais observé sur cet appareil. L’export de ce rapport réel n’a pas été exécuté.

Build 8 : des boutons Copier ont été ajoutés au tableau et aux fiches pour le numéro de série, l’ECID, l’IMEI et les séries de composants disponibles. Les boutons de numéro de série et d’IMEI ont été actionnés dans l’app avec les valeurs visuellement masquées ; ils ont affiché « Copié » après succès de l’écriture de la valeur source complète dans le presse-papiers. Le clic n’ouvre pas le détail du contrôle. Les contrôles sans valeur et les lignes Wi-Fi/Bluetooth ne proposent pas cette action. La fiche IMEI et le tableau ont été inspectés visuellement.

## Vérifications de la version 0.1.6

Les 47 tests du cœur passent. Six nouveaux tests couvrent le relevé initial sans fausse validation, les égalités/écarts, la conservation des erreurs de lecture, l’exclusion des mesures évolutives, l’identité ECID/modèle et la séparation démo/réel, l’import des schémas 2 et 3 depuis les valeurs lues uniquement, le rejet des rapports masqués/dupliqués/trop volumineux/incompatibles, les permissions des fichiers et la sauvegarde de la référence précédente. La comparaison conserve séparément le statut de diagnostic et le résultat de comparaison. Aucune valeur d’origine usine n’est inventée.

Essais natifs 0.1.6 : en aperçu, l’enregistrement produit quatre lignes « Relevé initial », puis une nouvelle lecture produit quatre valeurs identiques. L’import d’un rapport synthétique daté du 30 septembre avec un autre numéro de série produit trois égalités et un écart. L’import d’un rapport marqué masqué est refusé en français sans remplacer la référence précédente. Après sortie du mode aperçu, un Check réel de l’iPhone17,1 sous iOS 27.2 a été enregistré comme référence datée, puis relu : 23 valeurs identiques, zéro écart. Il s’agit de l’observation actuelle, sans certification usine. L’export natif masqué a été relu : schéma 3, provenance non certifiée, 23 comparaisons et toutes les valeurs/références sensibles masquées. Aucun identifiant réel n’a été ajouté au dépôt.

Après redémarrage du build 9, la référence enregistrée a été rechargée avec sa date d’origine. Un nouveau Check retrouve 23 valeurs identiques et zéro écart. Le tableau a été inspecté : les références sont renseignées et les numéros de série restent masqués. La signature du bundle et l’intégrité de l’archive de distribution ont été vérifiées.

## Vérifications de la version 0.1.7

Retouche visuelle uniquement : suppression des chevrons des lignes du Check et de leur espace dans l’en-tête ; remplacement des illustrations par GlassIcon et PhoneIllustration en SwiftUI. La compilation release et la vérification stricte de signature réussissent. Inspection native de la vue d’ensemble, des petites icônes de navigation, du tableau et de la carte IPSW : icônes lisibles, reflets visibles, colonnes alignées et absence de chevrons à droite des lignes. Un Check réel s’est terminé et le clic sur Modèle ouvre toujours la fiche détaillée. Les anciens PNG sont absents des ressources distribuées. Aucun changement du moteur de restauration et aucune restauration lancée. Les 47 tests du cœur précédemment validés n’ont pas été relancés pour cette retouche visuelle.

Build 11 : les rotations 2D et 3D de GlassIcon ont été supprimées pour toutes les tailles. Compilation release réussie ; après relance, l’icône IPSW a été inspectée dans l’app et apparaît droite, de face, avec ses reflets conservés.

## Vérifications de la version 0.1.8

Les 50 tests du cœur passent. Les trois nouveaux tests couvrent la distinction couleur de façade/boîtier, la correspondance exacte du modèle et du code de finition dans le catalogue, le repli neutre pour une finition absente ou inconnue, et la validation de la lecture ciblée sans écraser une valeur déjà présente.

Sur l’iPhone17,1 connecté, la réponse générale expose DeviceColor mais omet DeviceEnclosureColor ; la requête ciblée fournit le code 4. Le catalogue MobileDevices de macOS le résout en com.apple.iphone-16-pro-4. Dans l’app relancée, la carte affiche « iPhone 16 Pro » et la représentation système avec son cadre doré, de face. L’écran reste l’illustration système ; aucune capture du contenu de l’appareil n’a été demandée. Les images Apple sont chargées depuis macOS, sans copie dans le dépôt ou dans la distribution.

Le menu garde les icônes grises pour les rubriques inactives, colorées au survol et pour la rubrique sélectionnée ; la sélection colorée hors survol a été observée dans la vue d’ensemble. Le skill itelier-glass-ui est installé dans le dossier personnel Codex et conservé dans le projet, avec un exemple SwiftUI autonome. Son validateur passe et l’exemple a été vérifié par swiftc -typecheck.

## 0.2.0 · build 25 · Guided tour, appearance, language and Dock

- First-launch tour: six steps, previous/next, skip/close persisted, replay in Configuration. Does not start device operations or replace existing device selection. Safety recovery takes precedence.
- Dark (default), light and system appearance persisted; semantic palette for every page and sheet. French and English source-copy catalogue, interpolated arguments kept literal, selected language propagated to detached workers. Native system menus follow on next launch.
- Configuration / Infos: Designed in Belgium, MIT project, independent/open-source positioning and dependency attribution. No invented public repository URL.
- visionOS catalogues: IPSW.me + separate AppleDB visionOS index; original Vision Pro and M5 displayed. Apple-only downloads and existing-file verification unchanged. Direct restore explicitly rejected by the core validator; local backup disabled for Vision Pro. Guide links to Apple's Configurator + Developer Strap procedure.
- Removed typed CONSERVER/EFFACER confirmation; existing target, hash, mode and acknowledgment validation remains. Active restore mode captured separately for the progress badge.
- Device selector rendered inside the app bounds; sidebar includes device name, OS and serial copy. Close buttons share the same grey circular background in both themes.
- Dock tile: determinate progress, indeterminate ring, paused state, reduced-motion support, resets when idle. Dock menu exposes devices/navigation, download pause/resume/cancel and restore status. No restoration pause: firmware writing continues without suspension.

Validation: 72 core tests passing, including localization argument preservation/translation placeholders and Vision Pro catalogue/native-restore boundary. Native UI checked in French/dark and English/light: six tour pages, About, settings, contained device selector, visionOS catalogue. Standalone AppKit Dock integration check verifies progress/pause/indeterminate/reset, without touching a device. No real restore or backup launched by this validation.

Official Vision Pro reference: https://support.apple.com/guide/apple-configurator-mac/apd819aacb61/mac

## Build 26 · Device information sheet

The sidebar info button and Overview / Show all open a contained device information sheet with model artwork, identity, copyable serial/IMEIs, expandable technical information, storage and current battery charge. Quick actions navigate to existing pages without starting an operation. A lightweight read requests only lockdown identity, battery and disk domains; it reserves USB access against concurrent device operations and checks device identity. Opening while an operation is active shows available information without a new USB read. Data never comes from the reference screenshots; unavailable account/carrier/phone fields remain marked as not exposed.

Storage uses matching data-partition total and available-byte fields, never mixes data-partition free space with whole-disk size. Charge accepts only finite percentages from 0 to 100, without estimating battery health. Added a test for missing, invalid, full-disk and mismatched-partition values. 73 core tests pass.

## Build 29 · ReWork, fiches Batterie et Stockage

- Nom visible et produit distribuable : **ReWork**. Identifiant de bundle, préférences et dossiers historiques conservés ; import de références compatible avec les exports iTelier et ReWork.
- Cartes Batterie et Stockage de même hauteur et entièrement cliquables. Batterie : jauge native, capacités en mAh, cycles, tension, intensité, puissance calculée et série copiables ; rafraîchissement facultatif toutes les 15 secondes et export texte sans identifiants. Les capacités imbriquées dans `IORegistry.BatteryData` sont lues. Le champ `GasGauge.FullChargeCapacity` peut être un pourcentage et n’est jamais présenté comme des mAh.
- Stockage : sections Répartition, Mémoire flash et Caractéristiques techniques. `com.apple.disk_usage.factory` fournit les catégories supplémentaires ; `installation_proxy` fournit les tailles agrégées des applications et de leurs documents. Les noms des applications restent dans le helper et ne sont ni retournés ni enregistrés. PhotoUsage et CameraUsage ne sont jamais additionnés. Les compteurs incohérents ne produisent pas une répartition inventée.
- Espace utilisable : priorité à `AmountDataAvailable`, car `TotalDataAvailable` surestimait l’espace disponible sur l’appareil de validation. Les volumes système et données sont additionnés uniquement lorsque les deux couples capacité/disponible sont valides. L’espace purgeable n’est pas déduit d’une différence entre compteurs.
- Contrôleur NAND découvert dans l’inventaire IOService avec validation stricte du nom. Fournisseur, type annoncé dans le nom NAND, modèle, firmware, série et limites d’entrée/sortie proviennent de propriétés exactes du contrôleur.
- Opérateur : lecture des profils CarrierBundleInfoArray, y compris identifiant et version. Compte Apple : affichage explicitement masqué de la valeur `NonVolatileRAM.fm-account-masked` transmise par iOS.
- Fond personnel : lecture USB SpringBoardServices par un helper isolé, durée et sortie bornées ; image gardée en mémoire seulement pour les appareils connectés. L’horloge utilise l’heure et le fuseau communiqués par l’iPhone. La disposition est illustrative, pas une capture de l’écran verrouillé. Le fond iOS 27 de remplacement contesté n’est plus sélectionné.

Validation : compilation et signature du bundle ReWork ; **89 tests du cœur réussis**, y compris les tests de sécurité ajoutés par Claude. Lectures USB réelles validées pour la batterie, les catégories Photos et Applications, le contrôleur Hynix/TLC et le fond personnel. Vérification visuelle des fiches Batterie et Stockage, du compte masqué, de l’opérateur et du fond personnel avec horloge. Aucune restauration ni sauvegarde réelle lancée.

API du fond personnel : [libimobiledevice, sbservices_get_home_screen_wallpaper_pngdata](https://libimobiledevice.org/docs/libimobiledevice/latest/sbservices_8h_a750e1b69e7ddf098b8039ad5eb8993b6.html).
