# Low-Level Call

A Foundry project demonstrating Solidity's low-level `call()` for contract-to-contract calls and ETH transfers. The assignment contracts are `CallTarget` and `LowLevelCall`.

## Contracts

### `CallTarget`

`src/CallTarget.sol` is the receiver contract. It exposes `storedValue`, a `setValue(uint256)` function that changes and returns the stored value, a payable `receive()` function, and `deliberatelyRevert()` for exercising reverting targets. It emits events when the stored value changes or ETH arrives.

### `LowLevelCall`

`src/LowLevelCall.sol` is the caller contract. It demonstrates three ways to encode a call to `setValue(uint256)`:

- `setTargetValue()` uses `abi.encodeCall`.
- `setTargetValueWithSignature()` uses `abi.encodeWithSignature`.
- `setTargetValueWithSelector()` uses `abi.encodeWithSelector`.

Each function checks the low-level call's success flag, wraps failure data in `CallFailed`, validates that the returned data is exactly one ABI word, then decodes the `uint256` result. Malformed return data causes `InvalidReturnData`.

`sendEther(address payable,uint256)` sends ETH with `recipient.call{value: amount}("")`. It reports failed calls with `CallFailed` and emits `EtherSent` after success. ETH can be deposited into `LowLevelCall` by sending it with empty calldata.

## Security notes

- `sendEther` is restricted to the deployer (`owner`) so other accounts cannot direct the contract's pooled balance to arbitrary recipients.
- All three `setValue` call paths and `sendEther` use a reentrancy guard around their external interactions. The guard is reset after a successful call; if a call reverts, Solidity rolls back the guard update with the transaction.
- The zero address is rejected as an ETH recipient.
- Low-level call results are checked, and return data is length-checked before decoding to avoid decode failures on unexpected responses.
- ETH received by `LowLevelCall` is pooled and controlled by its owner; deposits are not tracked as individual user balances.
- `CallTarget` intentionally accepts and retains ETH for this receiver demonstration; its `locked-ether` lint warning is locally suppressed because an ETH withdrawal feature is outside the assignment scope.

## Build and test

Install [Foundry](https://book.getfoundry.sh/getting-started/installation), then from the project directory run:

```sh
forge build
forge test
```

`test/LowLevelCall.t.sol` covers all three calldata encodings, successful and failed calls, malformed return data, ETH transfers and balances, events, owner access, and reentrancy protection. Foundry's initial `Counter` scaffold files are also present and their tests run with `forge test`.

## Deployment

`script/Deploy.s.sol` deploys `CallTarget` and `LowLevelCall`. To simulate locally without broadcasting transactions:

```sh
forge script script/Deploy.s.sol
```

The simulation prints both contract addresses. To deploy to a chain, provide that chain's RPC endpoint and a configured Foundry signer, and use `--broadcast`:

```sh
forge script script/Deploy.s.sol --rpc-url <RPC_URL> --account <ACCOUNT_NAME> --broadcast
```

The `LowLevelCall` owner is the account that deploys it. Keep signer credentials out of source files and shell history.
