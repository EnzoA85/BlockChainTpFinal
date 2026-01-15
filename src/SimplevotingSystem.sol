// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract VotingNFT is ERC721, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    uint256 private tokenIdCounter = 0;

    event NFTMinted(address indexed to, uint256 indexed tokenId);

    constructor(address _minter) ERC721("VotingNFT", "VNFT") {
        _grantRole(MINTER_ROLE, _minter);
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    function mint(address to) public onlyRole(MINTER_ROLE) returns (uint256) {
        uint256 tokenId = tokenIdCounter;
        _safeMint(to, tokenId);
        emit NFTMinted(to, tokenId);
        tokenIdCounter++;
        return tokenId;
    }

    function getTotalMinted() public view returns (uint256) {
        return tokenIdCounter;
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}

contract SimplevotingSystem is AccessControl {
    
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant FOUNDER_ROLE = keccak256("FOUNDER_ROLE");
    bytes32 public constant WITHDRAWER_ROLE = keccak256("WITHDRAWER_ROLE");

    enum WorkflowState {
        REGISTER_CANDIDATES,
        FOUND_CANDIDATES,
        VOTE,
        COMPLETED
    }

    struct Candidate {
        uint id;
        string name;
        uint voteCount;
        uint fundedAmount;
    }

    WorkflowState public currentState;
    uint256 public voteStartTime;

    mapping(uint => Candidate) public candidates;
    mapping(address => bool) public voters;
    mapping(address => bool) public hasVotingNFT;
    mapping(uint => uint) public candidateFundings;
    
    uint[] private candidateIds;
    address[] public funders;

    VotingNFT public votingNFT;

    uint public winner;
    bool public winnerDesignated;

    event CandidateAdded(uint indexed candidateId, string name);
    event VoteCast(address indexed voter, uint indexed candidateId);
    event StateChanged(WorkflowState newState, uint256 timestamp);
    event CandidateFunded(uint indexed candidateId, address indexed founder, uint amount);
    event NFTMinted(address indexed voter, uint256 indexed tokenId);
    event WinnerDesignated(uint indexed candidateId, string name, uint voteCount);
    event FundsWithdrawn(address indexed withdrawer, uint amount);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
        _grantRole(FOUNDER_ROLE, msg.sender);
        _grantRole(WITHDRAWER_ROLE, msg.sender);

        currentState = WorkflowState.REGISTER_CANDIDATES;
        votingNFT = new VotingNFT(address(this));
        winner = 0;
        winnerDesignated = false;
    }

    modifier onlyState(WorkflowState _state) {
        require(
            currentState == _state,
            "Invalid workflow state for this action"
        );
        _;
    }

    modifier afterVoteStarted() {
        require(
            block.timestamp >= voteStartTime + 1 hours,
            "Voting has not started yet (wait 1 hour after VOTE state)"
        );
        _;
    }

    modifier noVotingNFT(address _voter) {
        require(
            !hasVotingNFT[_voter],
            "You already have a voting NFT"
        );
        _;
    }

    function changeWorkflowState(WorkflowState _newState)
        public
        onlyRole(ADMIN_ROLE)
    {
        require(
            uint(_newState) > uint(currentState),
            "Can only progress forward in workflow"
        );

        currentState = _newState;

        if (_newState == WorkflowState.VOTE) {
            voteStartTime = block.timestamp;
        }

        emit StateChanged(_newState, block.timestamp);
    }

    function addCandidate(string memory _name)
        public
        onlyRole(ADMIN_ROLE)
        onlyState(WorkflowState.REGISTER_CANDIDATES)
    {
        require(bytes(_name).length > 0, "Candidate name cannot be empty");

        uint candidateId = candidateIds.length + 1;
        candidates[candidateId] = Candidate({
            id: candidateId,
            name: _name,
            voteCount: 0,
            fundedAmount: 0
        });
        candidateIds.push(candidateId);

        emit CandidateAdded(candidateId, _name);
    }

    function fundCandidate(uint _candidateId)
        public
        payable
        onlyRole(FOUNDER_ROLE)
        onlyState(WorkflowState.FOUND_CANDIDATES)
    {
        require(msg.value > 0, "Must send some ETH to fund");
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );

        candidates[_candidateId].fundedAmount += msg.value;
        candidateFundings[_candidateId] += msg.value;

        bool isNewFunder = true;
        for (uint i = 0; i < funders.length; i++) {
            if (funders[i] == msg.sender) {
                isNewFunder = false;
                break;
            }
        }
        if (isNewFunder) {
            funders.push(msg.sender);
        }

        emit CandidateFunded(_candidateId, msg.sender, msg.value);
    }

    function getCandidateFunding(uint _candidateId) 
        public 
        view 
        returns (uint) 
    {
        return candidateFundings[_candidateId];
    }

    function vote(uint _candidateId)
        public
        onlyState(WorkflowState.VOTE)
        afterVoteStarted()
        noVotingNFT(msg.sender)
    {
        require(!voters[msg.sender], "You have already voted");
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );

        voters[msg.sender] = true;
        candidates[_candidateId].voteCount += 1;

        uint256 tokenId = votingNFT.mint(msg.sender);
        hasVotingNFT[msg.sender] = true;

        emit VoteCast(msg.sender, _candidateId);
        emit NFTMinted(msg.sender, tokenId);
    }

    function designateWinner()
        public
        onlyRole(ADMIN_ROLE)
        onlyState(WorkflowState.COMPLETED)
    {
        require(!winnerDesignated, "Winner already designated");
        require(candidateIds.length > 0, "No candidates registered");

        uint maxVotes = 0;
        uint winningId = 0;

        for (uint i = 0; i < candidateIds.length; i++) {
            uint candidateId = candidateIds[i];
            if (candidates[candidateId].voteCount > maxVotes) {
                maxVotes = candidates[candidateId].voteCount;
                winningId = candidateId;
            }
        }

        require(winningId > 0, "No candidate has votes");

        winner = winningId;
        winnerDesignated = true;

        emit WinnerDesignated(
            winningId,
            candidates[winningId].name,
            maxVotes
        );
    }

    function getWinner() 
        public 
        view 
        returns (uint, string memory, uint) 
    {
        require(winnerDesignated, "Winner not designated yet");
        return (
            winner,
            candidates[winner].name,
            candidates[winner].voteCount
        );
    }

    function withdrawFunds()
        public
        onlyRole(WITHDRAWER_ROLE)
        onlyState(WorkflowState.COMPLETED)
    {
        uint balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");

        (bool success, ) = msg.sender.call{value: balance}("");
        require(success, "Withdrawal failed");

        emit FundsWithdrawn(msg.sender, balance);
    }

    function getTotalVotes(uint _candidateId) public view returns (uint) {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        return candidates[_candidateId].voteCount;
    }

    function getCandidatesCount() public view returns (uint) {
        return candidateIds.length;
    }

    function getCandidate(uint _candidateId) 
        public 
        view 
        returns (Candidate memory) 
    {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        return candidates[_candidateId];
    }

    function getBalance() public view returns (uint) {
        return address(this).balance;
    }

    function getFunders() public view returns (address[] memory) {
        return funders;
    }

    function getAllCandidateIds() public view returns (uint[] memory) {
        return candidateIds;
    }

    function getCurrentState() public view returns (WorkflowState) {
        return currentState;
    }

    receive() external payable {}
}