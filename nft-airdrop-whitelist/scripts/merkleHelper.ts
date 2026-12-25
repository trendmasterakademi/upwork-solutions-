import { ethers } from "ethers";
import { MerkleTree } from "merkletreejs";
import keccak256 from "keccak256";

export interface Claim {
  address: string;
  amount: bigint;
}

/**
 * Computes the leaf hash for a claimant and amount matching Solidity's abi.encodePacked.
 */
export function hashClaim(address: string, amount: bigint): Buffer {
  const hash = ethers.solidityPackedKeccak256(
    ["address", "uint256"],
    [address, amount]
  );
  return Buffer.from(hash.slice(2), "hex");
}

/**
 * Generates a Merkle Tree from a list of claims.
 * Ensures pairs are sorted to match OpenZeppelin's verify logic.
 */
export function generateMerkleTree(claims: Claim[]): MerkleTree {
  const leaves = claims.map((c) => hashClaim(c.address, c.amount));
  return new MerkleTree(leaves, keccak256, { sortPairs: true });
}

/**
 * Generates a Merkle Root for the list of claims.
 */
export function getMerkleRoot(claims: Claim[]): string {
  const tree = generateMerkleTree(claims);
  return tree.getHexRoot();
}

/**
 * Generates a proof for a specific claimant and amount.
 */
export function getMerkleProof(claims: Claim[], address: string, amount: bigint): string[] {
  const tree = generateMerkleTree(claims);
  const leaf = hashClaim(address, amount);
  return tree.getHexProof(leaf);
}
