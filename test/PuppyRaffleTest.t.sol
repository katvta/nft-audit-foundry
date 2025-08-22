// SPDX-License-Identifier: MIT
pragma solidity ^0.7.6;
pragma experimental ABIEncoderV2;

import {Test, console} from "forge-std/Test.sol";
import {PuppyRaffle} from "../src/PuppyRaffle.sol";

/**
 * @title PuppyRaffleTest
 * @dev Contrato de teste para validação do protocolo PuppyRaffle
 * @notice Este contrato implementa uma série de testes para verificar a funcionalidade e segurança do PuppyRaffle
 */
contract PuppyRaffleTest is Test {
    PuppyRaffle puppyRaffle;
    uint256 entranceFee = 1e18; // Taxa de entrada definida como 1 ETH (10^18 wei)
    address playerOne = address(1); // Endereços de teste para jogadores
    address playerTwo = address(2);
    address playerThree = address(3);
    address playerFour = address(4);
    address feeAddress = address(99); // Endereço para receber as taxas
    uint256 duration = 1 days; // Duração do sorteio definida como 1 dia

    /**
     * @notice Configura o ambiente de teste
     * @dev Cria uma nova instância do contrato PuppyRaffle com parâmetros de teste
     */
    function setUp() public {
        puppyRaffle = new PuppyRaffle(
            entranceFee,
            feeAddress,
            duration
        );
    }

    //////////////////////
    /// Testes de Entrada no Sorteio ///
    /////////////////////

    /**
     * @notice Testa se um jogador pode entrar no sorteio
     * @dev Verifica se o jogador é adicionado corretamente ao array de jogadores
     */
    function testCanEnterRaffle() public {
        address[] memory players = new address[](1);
        players[0] = playerOne;
        puppyRaffle.enterRaffle{value: entranceFee}(players);
        assertEq(puppyRaffle.players(0), playerOne);
    }

    /**
     * @notice Testa que não é possível entrar sem pagar a taxa correta
     * @dev Verifica se o contrato reverte com a mensagem correta quando o valor enviado é insuficiente
     */
    function testCantEnterWithoutPaying() public {
        address[] memory players = new address[](1);
        players[0] = playerOne;
        vm.expectRevert("PuppyRaffle: Deve enviar o suficiente para entrar no sorteio");
        puppyRaffle.enterRaffle(players);
    }

    /**
     * @notice Testa se múltiplos jogadores podem entrar no sorteio
     * @dev Verifica se todos os jogadores são adicionados corretamente ao array
     */
    function testCanEnterRaffleMany() public {
        address[] memory players = new address[](2);
        players[0] = playerOne;
        players[1] = playerTwo;
        puppyRaffle.enterRaffle{value: entranceFee * 2}(players);
        assertEq(puppyRaffle.players(0), playerOne);
        assertEq(puppyRaffle.players(1), playerTwo);
    }

    /**
     * @notice Testa que não é possível entrar com múltiplos jogadores sem pagar o valor total
     * @dev Verifica a proteção contra subpagamento quando há múltiplos jogadores
     */
    function testCantEnterWithoutPayingMultiple() public {
        address[] memory players = new address[](2);
        players[0] = playerOne;
        players[1] = playerTwo;
        vm.expectRevert("PuppyRaffle: Deve enviar o suficiente para entrar no sorteio");
        puppyRaffle.enterRaffle{value: entranceFee}(players);
    }

    /**
     * @notice Testa que não é possível entrar com jogadores duplicados
     * @dev Verifica a validação de jogadores únicos
     */
    function testCantEnterWithDuplicatePlayers() public {
        address[] memory players = new address[](2);
        players[0] = playerOne;
        players[1] = playerOne;
        vm.expectRevert("PuppyRaffle: Jogador duplicado");
        puppyRaffle.enterRaffle{value: entranceFee * 2}(players);
    }

    /**
     * @notice Testa a detecção de duplicatas em um grupo maior de jogadores
     * @dev Verifica se o contrato identifica duplicatas mesmo quando não são adjacentes
     */
    function testCantEnterWithDuplicatePlayersMany() public {
        address[] memory players = new address[](3);
        players[0] = playerOne;
        players[1] = playerTwo;
        players[2] = playerOne;
        vm.expectRevert("PuppyRaffle: Jogador duplicado");
        puppyRaffle.enterRaffle{value: entranceFee * 3}(players);
    }

    //////////////////////
    /// Testes de Reembolso ///
    /////////////////////
    
    /**
     * @dev Modificador para configurar um jogador que entrou no sorteio
     * @notice Prepara o ambiente para testes de reembolso
     */
    modifier playerEntered() {
        address[] memory players = new address[](1);
        players[0] = playerOne;
        puppyRaffle.enterRaffle{value: entranceFee}(players);
        _;
    }

    /**
     * @notice Testa se um jogador pode obter reembolso
     * @dev Verifica se o saldo do jogador aumenta corretamente após o reembolso
     */
    function testCanGetRefund() public playerEntered {
        uint256 balanceBefore = address(playerOne).balance;
        uint256 indexOfPlayer = puppyRaffle.getActivePlayerIndex(playerOne);

        vm.prank(playerOne);
        puppyRaffle.refund(indexOfPlayer);

        assertEq(address(playerOne).balance, balanceBefore + entranceFee);
    }

    /**
     * @notice Testa se o reembolso remove o jogador do array
     * @dev Verifica se o jogador é marcado como endereço zero após o reembolso
     */
    function testGettingRefundRemovesThemFromArray() public playerEntered {
        uint256 indexOfPlayer = puppyRaffle.getActivePlayerIndex(playerOne);

        vm.prank(playerOne);
        puppyRaffle.refund(indexOfPlayer);

        assertEq(puppyRaffle.players(0), address(0));
    }

    /**
     * @notice Testa que apenas o jogador pode solicitar seu próprio reembolso
     * @dev Verifica a proteção contra reembolsos não autorizados
     */
    function testOnlyPlayerCanRefundThemself() public playerEntered {
        uint256 indexOfPlayer = puppyRaffle.getActivePlayerIndex(playerOne);
        vm.expectRevert("PuppyRaffle: Apenas o jogador pode solicitar reembolso");
        vm.prank(playerTwo);
        puppyRaffle.refund(indexOfPlayer);
    }

    //////////////////////
    /// Testes de getActivePlayerIndex ///
    /////////////////////
    
    /**
     * @notice Testa a função de obtenção de índice com múltiplos jogadores
     * @dev Verifica se os índices são atribuídos corretamente aos jogadores
     */
    function testGetActivePlayerIndexManyPlayers() public {
        address[] memory players = new address[](2);
        players[0] = playerOne;
        players[1] = playerTwo;
        puppyRaffle.enterRaffle{value: entranceFee * 2}(players);

        assertEq(puppyRaffle.getActivePlayerIndex(playerOne), 0);
        assertEq(puppyRaffle.getActivePlayerIndex(playerTwo), 1);
    }

    //////////////////////
    /// Testes de seleção de vencedor ///
    /////////////////////
    
    /**
     * @dev Modificador para configurar quatro jogadores no sorteio
     * @notice Prepara o ambiente para testes de seleção de vencedor
     */
    modifier playersEntered() {
        address[] memory players = new address[](4);
        players[0] = playerOne;
        players[1] = playerTwo;
        players[2] = playerThree;
        players[3] = playerFour;
        puppyRaffle.enterRaffle{value: entranceFee * 4}(players);
        _;
    }

    /**
     * @notice Testa que não é possível selecionar vencedor antes do término do sorteio
     * @dev Verifica a proteção contra seleção prematura de vencedor
     */
    function testCantSelectWinnerBeforeRaffleEnds() public playersEntered {
        vm.expectRevert("PuppyRaffle: Raffle not finished yet");
        puppyRaffle.selectWinner();
    }

    /**
     * @notice Testa que não é possível selecionar vencedor com menos de 4 jogadores
     * @dev Verifica a regra de mínimo de 4 jogadores
     */
    function testCantSelectWinnerWithFewerThanFourPlayers() public {
        address[] memory players = new address[](3);
        players[0] = playerOne;
        players[1] = playerTwo;
        players[2] = address(3);
        puppyRaffle.enterRaffle{value: entranceFee * 3}(players);

        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        vm.expectRevert("PuppyRaffle: Precisa de pelo menos 4 jogadores");
        puppyRaffle.selectWinner();
    }

    /**
     * @notice Testa a seleção de vencedor
     * @dev Verifica se o vencedor é selecionado corretamente
     */
    function testSelectWinner() public playersEntered {
        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        puppyRaffle.selectWinner();
        assertEq(puppyRaffle.previousWinner(), playerFour);
    }

    /**
     * @notice Testa se o vencedor recebe o pagamento correto
     * @dev Verifica a divisão correta dos fundos (80% para o vencedor)
     */
    function testSelectWinnerGetsPaid() public playersEntered {
        uint256 balanceBefore = address(playerFour).balance;

        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        uint256 expectedPayout = ((entranceFee * 4) * 80 / 100);

        puppyRaffle.selectWinner();
        assertEq(address(playerFour).balance, balanceBefore + expectedPayout);
    }

    /**
     * @notice Testa se o vencedor recebe um NFT de cachorro
     * @dev Verifica a cunhagem do NFT após a seleção do vencedor
     */
    function testSelectWinnerGetsAPuppy() public playersEntered {
        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        puppyRaffle.selectWinner();
        assertEq(puppyRaffle.balanceOf(playerFour), 1);
    }

    /**
     * @notice Testa se o URI do token é gerado corretamente
     * @dev Verifica a estrutura do tokenURI com dados de raridade
     */
    function testPuppyUriIsRight() public playersEntered {
        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        string memory expectedTokenUri =
            "data:application/json;base64,eyJuYW1lIjoiUHVwcHkgUmFmZmxlIiwgImRlc2NyaXB0aW9uIjoiQW4gYWRvcmFibGUgcHVwcHkhIiwgImF0dHJpYnV0ZXMiOiBbeyJ0cmFpdF90eXBlIjogInJhcml0eSIsICJ2YWx1ZSI6IGNvbW1vbn1dLCAiaW1hZ2UiOiJpcGZzOi8vUW1Tc1lSeDNMcERBYjFHWlFtN3paMUF1SFpqZmJQa0Q2SjdzOXI0MXh1MW1mOCJ9";

        puppyRaffle.selectWinner();
        assertEq(puppyRaffle.tokenURI(0), expectedTokenUri);
    }

    //////////////////////
    /// Testes de withdrawFees ///
    /////////////////////
    
    /**
     * @notice Testa que não é possível retirar taxas com jogadores ativos
     * @dev Verifica a proteção contra retirada prematura de taxas
     */
    function testCantWithdrawFeesIfPlayersActive() public playersEntered {
        vm.expectRevert("PuppyRaffle: Atualmente ha jogadores ativos!");
        puppyRaffle.withdrawFees();
    }

    /**
     * @notice Testa a retirada de taxas após o término do sorteio
     * @dev Verifica se as taxas (20%) são transferidas corretamente para o feeAddress
     */
    function testWithdrawFees() public playersEntered {
        vm.warp(block.timestamp + duration + 1);
        vm.roll(block.number + 1);

        uint256 expectedPrizeAmount = ((entranceFee * 4) * 20) / 100;

        puppyRaffle.selectWinner();
        puppyRaffle.withdrawFees();
        assertEq(address(feeAddress).balance, expectedPrizeAmount);
    }
}