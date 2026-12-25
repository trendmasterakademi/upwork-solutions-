// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title AirdropClaim
 * @dev Distributes ERC20 tokens to whitelisted users verified off-chain via Merkle Trees,
 * with optional on-chain eligibility checks (requiring holding of a specific ERC20 or ERC721 token).
 */
contract AirdropClaim is Ownable, ReentrancyGuard {
    // The token being distributed as an airdrop
    address public immutable airdropToken;
    
    // The current Merkle root of the whitelist
    bytes32 public merkleRoot;

    // Optional ERC20 token holding requirement
    address public erc20EligibilityToken;
    uint256 public erc20MinHolding;

    // Optional ERC721 NFT holding requirement
    address public nftEligibilityCollection;
    uint256 public nftMinHolding;

    // Tracking claimed addresses to prevent double spending
    mapping(address => bool) public hasClaimed;

    // Custom errors for gas efficiency
    error AlreadyClaimed();
    error InvalidProof();
    error IneligibleERC20Holding(uint256 currentBalance, uint256 requiredBalance);
    error IneligibleNFTHolding(uint256 currentBalance, uint256 requiredBalance);
    error TokenTransferFailed();

    event Claimed(address indexed claimant, uint256 amount);
    event MerkleRootUpdated(bytes32 indexed oldRoot, bytes32 indexed newRoot);
    event ERC20EligibilityUpdated(address indexed token, uint256 minBalance);
    event NFTEligibilityUpdated(address indexed collection, uint256 minBalance);

    constructor(
        address _airdropToken,
        bytes32 _merkleRoot,
        address _initialOwner
    ) Ownable(_initialOwner) {
        require(_airdropToken != address(0), "Invalid token address");
        airdropToken = _airdropToken;
        merkleRoot = _merkleRoot;
    }

    /**
     * @notice Allows a whitelisted user to claim their airdrop if they meet eligibility conditions
     * @param amount The whitelisted amount of tokens to claim
     * @param proof The Merkle proof showing the caller is in the whitelist
     */
    function claim(uint256 amount, bytes32[] calldata proof) external nonReentrant {
        // 1. Double spend prevention
        if (hasClaimed[msg.sender]) revert AlreadyClaimed();

        // 2. Verify Merkle Proof
        // Leaf is hashed as keccak256(abi.encodePacked(claimant, amount))
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender, amount));
        if (!MerkleProof.verify(proof, merkleRoot, leaf)) revert InvalidProof();

        // 3. On-chain eligibility checks
        if (erc20EligibilityToken != address(0)) {
            uint256 bal = IERC20(erc20EligibilityToken).balanceOf(msg.sender);
            if (bal < erc20MinHolding) revert IneligibleERC20Holding(bal, erc20MinHolding);
        }

        if (nftEligibilityCollection != address(0)) {
            uint256 bal = IERC721(nftEligibilityCollection).balanceOf(msg.sender);
            if (bal < nftMinHolding) revert IneligibleNFTHolding(bal, nftMinHolding);
        }

        // 4. Update state (Effects)
        hasClaimed[msg.sender] = true;

        // 5. Transfer tokens (Interactions)
        bool success = IERC20(airdropToken).transfer(msg.sender, amount);
        if (!success) revert TokenTransferFailed();

        emit Claimed(msg.sender, amount);
    }

    /**
     * @notice Updates the Merkle Root for whitelisting (Only Owner)
     */
    function setMerkleRoot(bytes32 _merkleRoot) external onlyOwner {
        emit MerkleRootUpdated(merkleRoot, _merkleRoot);
        merkleRoot = _merkleRoot;
    }

    /**
     * @notice Configures ERC20 token eligibility rules (Only Owner)
     */
    function setERC20Eligibility(address _token, uint256 _minBalance) external onlyOwner {
        erc20EligibilityToken = _token;
        erc20MinHolding = _minBalance;
        emit ERC20EligibilityUpdated(_token, _minBalance);
    }

    /**
     * @notice Configures ERC721 NFT eligibility rules (Only Owner)
     */
    function setNFTEligibility(address _collection, uint256 _minBalance) external onlyOwner {
        nftEligibilityCollection = _collection;
        nftMinHolding = _minBalance;
        emit NFTEligibilityUpdated(_collection, _minBalance);
    }

    /**
     * @notice Withdraws any ERC20 token locked in the contract (Only Owner)
     */
    function withdrawTokens(address _token, uint256 _amount) external onlyOwner {
        require(_token != address(0), "Invalid token address");
        bool success = IERC20(_token).transfer(msg.sender, _amount);
        if (!success) revert TokenTransferFailed();
    }
}
