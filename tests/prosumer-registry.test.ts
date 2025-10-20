import { describe, it, expect, beforeEach } from "vitest";
import { uintCV, principalCV, stringAsciiCV, bufferCV, boolCV } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;
const wallet2 = accounts.get("wallet_2")!;

describe("prosumer-registry contract", () => {
  beforeEach(() => {
    simnet.setEpoch("2.1");
  });

  describe("Registration", () => {
    it("should allow prosumer to register meter", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject duplicate meter registration", () => {
      simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter2")],
        wallet2
      );
      expect(result.result).toBeErr(uintCV(6));
    });
  });

  describe("Queries", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
    });

    it("should return prosumer info", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "get-prosumer-info",
        [principalCV(wallet1)],
        deployer
      );
      expect(result.result.type).toBe("ok");
    });

    it("should return meter owner", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "get-meter-owner",
        [stringAsciiCV("METER-001")],
        deployer
      );
      expect(result.result.type).toBe("ok");
    });
  });

  describe("Gaia URI Updates", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
    });

    it("should allow prosumer to update Gaia URI", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "update-gaia-uri",
        [stringAsciiCV("gaia://example.com/data")],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject Gaia URI update by non-registered user", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "update-gaia-uri",
        [stringAsciiCV("gaia://example.com/data")],
        wallet2
      );
      expect(result.result).toBeErr(uintCV(3));
    });
  });

  describe("Meter Data Anchoring", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
    });

    it("should allow prosumer to anchor meter data hash", () => {
      const hashBuffer = new Uint8Array(32);
      hashBuffer.set([0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef]);
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "anchor-meter-data-hash",
        [stringAsciiCV("METER-001"), bufferCV(hashBuffer)],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject hash anchoring by non-registered user", () => {
      const hashBuffer = new Uint8Array(32);
      hashBuffer.set([0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef, 0x12, 0x34, 0x56, 0x78, 0x90, 0xab, 0xcd, 0xef]);
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "anchor-meter-data-hash",
        [stringAsciiCV("METER-001"), bufferCV(hashBuffer)],
        wallet2
      );
      expect(result.result).toBeErr(uintCV(3));
    });
  });

  describe("Account Activation/Deactivation", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "prosumer-registry",
        "register-meter",
        [stringAsciiCV("METER-001"), stringAsciiCV("gaia://example.com/meter1")],
        wallet1
      );
    });

    it("should allow prosumer to deactivate account", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "deactivate-account",
        [],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should allow prosumer to reactivate account", () => {
      simnet.callPublicFn(
        "prosumer-registry",
        "deactivate-account",
        [],
        wallet1
      );
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "reactivate-account",
        [principalCV(wallet1)],
        deployer
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject deactivation by non-registered user", () => {
      const result = simnet.callPublicFn(
        "prosumer-registry",
        "deactivate-account",
        [],
        wallet2
      );
      expect(result.result).toBeErr(uintCV(3));
    });
  });
});
