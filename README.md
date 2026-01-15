# Simple Voting System – Solidity / Foundry

Projet réalisé dans le cadre du TP Final de développement blockchain.

## Description

Ce projet implémente un système de vote décentralisé en Solidity avec :
- Gestion des rôles via OpenZeppelin (ADMIN, FOUNDER, WITHDRAWER)
- Workflow de vote contrôlé (REGISTER → FUND → VOTE → COMPLETED)
- Financement des candidats en ETH
- Vote conditionné par un NFT (ERC721)
- Désignation du vainqueur
- Retrait sécurisé des fonds

## Technologies
- Solidity ^0.8.26
- OpenZeppelin
- Foundry (Forge, Anvil)
- Réseau : **Sepolia Testnet**

---

## Déploiement sur Sepolia

Le smart contract a été déployé sur le réseau **Sepolia**.

### Transaction de déploiement
- **Hash** :  
`0xabeacc1e2d21c319435eeec3e0ca456a9d1f5dd199354a046a417de694983571`

- **Lien Etherscan** :  
https://sepolia.etherscan.io/tx/0xabeacc1e2d21c319435eeec3e0ca456a9d1f5dd199354a046a417de694983571

### Adresse du contrat
`0x5bff3aD3338298401E19d3cE22ed5Cd6C2d9BC79`

---

## Tests unitaires

Les tests unitaires ont été réalisés avec Foundry et couvrent :
- Gestion des rôles
- Workflow de vote
- Financement des candidats
- Vote avec délai d’une heure
- Attribution des NFT
- Désignation du gagnant
- Retrait des fonds

---

## Commandes utiles

```bash
forge build
forge test
forge script scr