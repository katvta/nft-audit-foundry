// SPDX-License-Identifier: MIT
pragma solidity ^0.7.6;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import {Base64} from "lib/base64/base64.sol";

/// @title PuppyRaffle
/// @author PuppyLoveDAO
/// @notice Este projeto é para participar de um sorteio para ganhar um NFT de cachorro fofo. O protocolo deve fazer o seguinte:
/// 1. Chamar a função `enterRaffle` com os seguintes parâmetros:
///    1. `address[] participants`: Uma lista de endereços que participam. Você pode usar isso para entrar várias vezes, ou você e um grupo de seus amigos.
/// 2. Endereços duplicados não são permitidos
/// 3. Os usuários podem obter reembolso de seu bilhete e `value` se chamarem a função `refund`
/// 4. A cada X segundos, o sorteio poderá sortear um vencedor e cunhar um cachorro aleatório
/// 5. O proprietário do protocolo definirá um feeAddress para receber uma parte do `value`, e o restante dos fundos será enviado para o vencedor do cachorro.
contract PuppyRaffle is ERC721, Ownable {
    using Address for address payable;

    uint256 public immutable entranceFee;

    address[] public players;
    uint256 public raffleDuration;
    uint256 public raffleStartTime;
    address public previousWinner;

    // Fazemos empacotamento de armazenamento para economizar gás
    address public feeAddress;
    uint64 public totalFees = 0;

    // mapeamentos para acompanhar as características dos tokens
    mapping(uint256 => uint256) public tokenIdToRarity;
    mapping(uint256 => string) public rarityToUri;
    mapping(uint256 => string) public rarityToName;

    // Estatísticas para o cachorro comum (pug)
    string private commonImageUri = "ipfs://QmSsYRx3LpDAb1GZQm7zZ1AuHZjfbPkD6J7s9r41xu1mf8";
    uint256 public constant COMMON_RARITY = 70;
    string private constant COMMON = "common";

    // Estatísticas para o cachorro raro (st. bernard)
    string private rareImageUri = "ipfs://QmUPjADFGEKmfohdTaNcWhp7VGk26h5jXDA7v3VtTnTLcW";
    uint256 public constant RARE_RARITY = 25;
    string private constant RARE = "rare";

    // Estatísticas para o cachorro lendário (shiba inu)
    string private legendaryImageUri = "ipfs://QmYx6GsYAKnNzZ9A6NvEKV9nf1VaDzJrqDR23Y8YSkebLU";
    uint256 public constant LEGENDARY_RARITY = 5;
    string private constant LEGENDARY = "legendary";

    // Eventos
    event RaffleEnter(address[] newPlayers);
    event RaffleRefunded(address player);
    event FeeAddressChanged(address newFeeAddress);

    /// @param _entranceFee o custo em wei para entrar no sorteio
    /// @param _feeAddress o endereço para enviar as taxas
    /// @param _raffleDuration a duração em segundos do sorteio
    constructor(uint256 _entranceFee, address _feeAddress, uint256 _raffleDuration) ERC721("Puppy Raffle", "PR") {
        entranceFee = _entranceFee;
        feeAddress = _feeAddress;
        raffleDuration = _raffleDuration;
        raffleStartTime = block.timestamp;

        rarityToUri[COMMON_RARITY] = commonImageUri;
        rarityToUri[RARE_RARITY] = rareImageUri;
        rarityToUri[LEGENDARY_RARITY] = legendaryImageUri;

        rarityToName[COMMON_RARITY] = COMMON;
        rarityToName[RARE_RARITY] = RARE;
        rarityToName[LEGENDARY_RARITY] = LEGENDARY;
    }

    /// @notice é assim que os jogadores entram no sorteio
    /// @notice eles devem pagar a taxa de entrada * o número de jogadores
    /// @notice participantes duplicados não são permitidos
    /// @param newPlayers a lista de jogadores para entrar no sorteio
    function enterRaffle(address[] memory newPlayers) public payable {
        require(msg.value == entranceFee * newPlayers.length, "PuppyRaffle: Deve enviar o suficiente para entrar no sorteio");
        for (uint256 i = 0; i < newPlayers.length; i++) {
            players.push(newPlayers[i]);
        }

        // Verifica duplicatas
        for (uint256 i = 0; i < players.length - 1; i++) {
            for (uint256 j = i + 1; j < players.length; j++) {
                require(players[i] != players[j], "PuppyRaffle: Jogador duplicado");
            }
        }
        emit RaffleEnter(newPlayers);
    }

    /// @param playerIndex o índice do jogador a ser reembolsado. Você pode encontrá-lo externamente chamando `getActivePlayerIndex`
    /// @dev Esta função permitirá que haja espaços em branco no array
    function refund(uint256 playerIndex) public {
        address playerAddress = players[playerIndex];
        require(playerAddress == msg.sender, "PuppyRaffle: Apenas o jogador pode solicitar reembolso");
        require(playerAddress != address(0), "PuppyRaffle: Jogador ja reembolsado, ou nao esta ativo");

        payable(msg.sender).sendValue(entranceFee);

        players[playerIndex] = address(0);
        emit RaffleRefunded(playerAddress);
    }

    /// @notice uma maneira de obter o índice no array
    /// @param player o endereço de um jogador no sorteio
    /// @return o índice do jogador no array, se não estiver ativo, retorna 0
    function getActivePlayerIndex(address player) external view returns (uint256) {
        for (uint256 i = 0; i < players.length; i++) {
            if (players[i] == player) {
                return i;
            }
        }
        return 0;
    }

    /// @notice esta função selecionará um vencedor e cunhará um cachorro
    /// @notice deve haver pelo menos 4 jogadores e a duração deve ter ocorrido
    /// @notice o vencedor anterior é armazenado na variável previousWinner
    /// @dev usamos um hash de dados on-chain para gerar os números aleatórios
    /// @dev redefinimos o array de jogadores ativos após a seleção do vencedor
    /// @dev enviamos 80% dos fundos para o vencedor, os outros 20% vão para o feeAddress
    function selectWinner() external {
        require(block.timestamp >= raffleStartTime + raffleDuration, "PuppyRaffle: Sorteio ainda nao terminou");
        require(players.length >= 4, "PuppyRaffle: Precisa de pelo menos 4 jogadores");
        uint256 winnerIndex =
            uint256(keccak256(abi.encodePacked(msg.sender, block.timestamp, block.difficulty))) % players.length;
        address winner = players[winnerIndex];
        uint256 totalAmountCollected = players.length * entranceFee;
        uint256 prizePool = (totalAmountCollected * 80) / 100;
        uint256 fee = (totalAmountCollected * 20) / 100;
        totalFees = totalFees + uint64(fee);

        uint256 tokenId = totalSupply();

        // Usamos um RNG diferente do winnerIndex para determinar a raridade
        uint256 rarity = uint256(keccak256(abi.encodePacked(msg.sender, block.difficulty))) % 100;
        if (rarity <= COMMON_RARITY) {
            tokenIdToRarity[tokenId] = COMMON_RARITY;
        } else if (rarity <= COMMON_RARITY + RARE_RARITY) {
            tokenIdToRarity[tokenId] = RARE_RARITY;
        } else {
            tokenIdToRarity[tokenId] = LEGENDARY_RARITY;
        }

        delete players;
        raffleStartTime = block.timestamp;
        previousWinner = winner;
        (bool success,) = winner.call{value: prizePool}("");
        require(success, "PuppyRaffle: Falha ao enviar o premio para o vencedor");
        _safeMint(winner, tokenId);
    }

    /// @notice esta função retirará as taxas para o feeAddress
    function withdrawFees() external {
        require(address(this).balance == uint256(totalFees), "PuppyRaffle: Atualmente ha jogadores ativos!");
        uint256 feesToWithdraw = totalFees;
        totalFees = 0;
        (bool success,) = feeAddress.call{value: feesToWithdraw}("");
        require(success, "PuppyRaffle: Falha ao retirar taxas");
    }

    /// @notice apenas o proprietário do contrato pode alterar o feeAddress
    /// @param newFeeAddress o novo endereço para enviar taxas
    function changeFeeAddress(address newFeeAddress) external onlyOwner {
        feeAddress = newFeeAddress;
        emit FeeAddressChanged(newFeeAddress);
    }

    /// @notice esta função retornará true se o msg.sender for um jogador ativo
    function _isActivePlayer() internal view returns (bool) {
        for (uint256 i = 0; i < players.length; i++) {
            if (players[i] == msg.sender) {
                return true;
            }
        }
        return false;
    }

    /// @notice isso poderia ser uma variável constante
    function _baseURI() internal pure returns (string memory) {
        return "data:application/json;base64,";
    }

    /// @notice esta função retornará o URI para o token
    /// @param tokenId o Id do NFT
    function tokenURI(uint256 tokenId) public view virtual override returns (string memory) {
        require(_exists(tokenId), "PuppyRaffle: Consulta de URI para token inexistente");

        uint256 rarity = tokenIdToRarity[tokenId];
        string memory imageURI = rarityToUri[rarity];
        string memory rareName = rarityToName[rarity];

        return string(
            abi.encodePacked(
                _baseURI(),
                Base64.encode(
                    bytes(
                        abi.encodePacked(
                            '{"name":"',
                            name(),
                            '", "description":"Um cachorro adoravel!", ',
                            '"attributes": [{"trait_type": "rarity", "value": ',
                            rareName,
                            '}], "image":"',
                            imageURI,
                            '"}'
                        )
                    )
                )
            )
        );
    }
}