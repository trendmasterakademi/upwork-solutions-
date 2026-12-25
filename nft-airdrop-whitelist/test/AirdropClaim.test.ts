import { expect } from "chai";
import { ethers } from "hardhat";
import { getMerkleRoot, getMerkleProof, Claim } from "../scripts/merkleHelper";
import { AirdropClaim, MockERC20, MockERC721 } from "../typechain-types";
import { HardhatEthersSigner } from "@nomicfoundation/hardhat-ethers/signers";

describe("AirdropClaim Contract", function () {
  let airdropToken: MockERC20;
  let eligibilityToken: MockERC20;
  let eligibilityNFT: MockERC721;
  let airdropClaim: AirdropClaim;

  let owner: HardhatEthersSigner;
  let alice: HardhatEthersSigner;
  let bob: HardhatEthersSigner;
  let charlie: HardhatEthersSigner;

  let claims: Claim[];
  let merkleRoot: string;

  beforeEach(async function () {
    [owner, alice, bob, charlie] = await ethers.getSigners();

    // 1. Deploy Tokens
    const MockERC20Factory = await ethers.getContractFactory("MockERC20");
    airdropToken = await MockERC20Factory.deploy("Airdrop Token", "AIR", ethers.parseEther("1000000"));
    eligibilityToken = await MockERC20Factory.deploy("Eligibility Token", "ELG", ethers.parseEther("1000000"));

    const MockERC721Factory = await ethers.getContractFactory("MockERC721");
    eligibilityNFT = await MockERC721Factory.deploy("Eligibility NFT", "ENFT");

    // 2. Setup Whitelist (Alice and Bob are whitelisted, Charlie is not)
    claims = [
      { address: alice.address, amount: ethers.parseEther("1000") },
      { address: bob.address, amount: ethers.parseEther("2500") },
    ];
    merkleRoot = getMerkleRoot(claims);

    // 3. Deploy AirdropClaim Contract
    const AirdropClaimFactory = await ethers.getContractFactory("AirdropClaim");
    airdropClaim = await AirdropClaimFactory.deploy(
      await airdropToken.getAddress(),
      merkleRoot,
      owner.address
    );

    // 4. Fund Airdrop Contract with Tokens
    await airdropToken.transfer(await airdropClaim.getAddress(), ethers.parseEther("50000"));
  });

  describe("Deployment & Configuration", function () {
    it("Should set the correct configurations", async function () {
      expect(await airdropClaim.airdropToken()).to.equal(await airdropToken.getAddress());
      expect(await airdropClaim.merkleRoot()).to.equal(merkleRoot);
      expect(await airdropClaim.owner()).to.equal(owner.address);
    });

    it("Should allow owner to update Merkle Root", async function () {
      const newRoot = ethers.keccak256(ethers.toUtf8Bytes("newRoot"));
      await expect(airdropClaim.connect(owner).setMerkleRoot(newRoot))
        .to.emit(airdropClaim, "MerkleRootUpdated")
        .withArgs(merkleRoot, newRoot);

      expect(await airdropClaim.merkleRoot()).to.equal(newRoot);
    });

    it("Should fail if non-owner tries to update Merkle Root", async function () {
      const newRoot = ethers.keccak256(ethers.toUtf8Bytes("newRoot"));
      await expect(airdropClaim.connect(alice).setMerkleRoot(newRoot))
        .to.be.revertedWithCustomError(airdropClaim, "OwnableUnauthorizedAccount");
    });
  });

  describe("Airdrop Claiming - Standard Whitelist", function () {
    it("Should allow whitelisted user to claim successfully", async function () {
      const amount = ethers.parseEther("1000");
      const proof = getMerkleProof(claims, alice.address, amount);

      const balBefore = await airdropToken.balanceOf(alice.address);

      await expect(airdropClaim.connect(alice).claim(amount, proof))
        .to.emit(airdropClaim, "Claimed")
        .withArgs(alice.address, amount);

      const balAfter = await airdropToken.balanceOf(alice.address);
      expect(balAfter - balBefore).to.equal(amount);
      expect(await airdropClaim.hasClaimed(alice.address)).to.be.true;
    });

    it("Should prevent double claiming", async function () {
      const amount = ethers.parseEther("1000");
      const proof = getMerkleProof(claims, alice.address, amount);

      await airdropClaim.connect(alice).claim(amount, proof);

      await expect(airdropClaim.connect(alice).claim(amount, proof))
        .to.be.revertedWithCustomError(airdropClaim, "AlreadyClaimed");
    });

    it("Should reject claim with invalid proof", async function () {
      const amount = ethers.parseEther("1000");
      const proof = getMerkleProof(claims, alice.address, amount);

      // Alice tries to claim Bob's amount
      await expect(airdropClaim.connect(alice).claim(ethers.parseEther("2500"), proof))
        .to.be.revertedWithCustomError(airdropClaim, "InvalidProof");

      // Charlie (non-whitelisted) tries to claim
      const charlieProof = getMerkleProof(claims, charlie.address, ethers.parseEther("1000"));
      await expect(airdropClaim.connect(charlie).claim(ethers.parseEther("1000"), charlieProof))
        .to.be.revertedWithCustomError(airdropClaim, "InvalidProof");
    });
  });

  describe("Airdrop Claiming - Eligibility Requirements", function () {
    describe("ERC20 Holding Requirement", function () {
      beforeEach(async function () {
        const requiredBalance = ethers.parseEther("50");
        await airdropClaim.connect(owner).setERC20Eligibility(
          await eligibilityToken.getAddress(),
          requiredBalance
        );
      });

      it("Should block claim if claimant does not hold enough ERC20 eligibility token", async function () {
        const amount = ethers.parseEther("1000");
        const proof = getMerkleProof(claims, alice.address, amount);

        // Alice currently holds 0 ELG
        await expect(airdropClaim.connect(alice).claim(amount, proof))
          .to.be.revertedWithCustomError(airdropClaim, "IneligibleERC20Holding")
          .withArgs(0, ethers.parseEther("50"));
      });

      it("Should allow claim if claimant holds enough ERC20 eligibility token", async function () {
        const amount = ethers.parseEther("1000");
        const proof = getMerkleProof(claims, alice.address, amount);

        // Mint ELG tokens to Alice
        await eligibilityToken.mint(alice.address, ethers.parseEther("50"));

        await expect(airdropClaim.connect(alice).claim(amount, proof))
          .to.emit(airdropClaim, "Claimed")
          .withArgs(alice.address, amount);
      });
    });

    describe("ERC721 NFT Holding Requirement", function () {
      beforeEach(async function () {
        await airdropClaim.connect(owner).setNFTEligibility(
          await eligibilityNFT.getAddress(),
          1 // Must hold at least 1 NFT
        );
      });

      it("Should block claim if claimant does not hold the eligibility NFT", async function () {
        const amount = ethers.parseEther("1000");
        const proof = getMerkleProof(claims, alice.address, amount);

        // Alice holds 0 NFT
        await expect(airdropClaim.connect(alice).claim(amount, proof))
          .to.be.revertedWithCustomError(airdropClaim, "IneligibleNFTHolding")
          .withArgs(0, 1);
      });

      it("Should allow claim if claimant holds the eligibility NFT", async function () {
        const amount = ethers.parseEther("1000");
        const proof = getMerkleProof(claims, alice.address, amount);

        // Mint NFT to Alice
        await eligibilityNFT.mint(alice.address);

        await expect(airdropClaim.connect(alice).claim(amount, proof))
          .to.emit(airdropClaim, "Claimed")
          .withArgs(alice.address, amount);
      });
    });
  });

  describe("Owner Administrative Tasks", function () {
    it("Should allow owner to withdraw stuck tokens", async function () {
      const initialBal = await airdropToken.balanceOf(owner.address);
      const withdrawAmount = ethers.parseEther("1000");

      await expect(airdropClaim.connect(owner).withdrawTokens(await airdropToken.getAddress(), withdrawAmount))
        .to.not.be.reverted;

      const finalBal = await airdropToken.balanceOf(owner.address);
      expect(finalBal - initialBal).to.equal(withdrawAmount);
    });

    it("Should fail if non-owner tries to withdraw tokens", async function () {
      await expect(airdropClaim.connect(alice).withdrawTokens(await airdropToken.getAddress(), ethers.parseEther("100")))
        .to.be.revertedWithCustomError(airdropClaim, "OwnableUnauthorizedAccount");
    });
  });
});
