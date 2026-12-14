// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
// ABI-compatible subset of VRF v2.5. For production use the official consumer base.
interface IVRFCoordinator {
    struct RandomWordsRequest { bytes32 keyHash; uint256 subId; uint16 requestConfirmations; uint32 callbackGasLimit; uint32 numWords; bytes extraArgs; }
    function requestRandomWords(RandomWordsRequest calldata req) external returns(uint256);
}
contract TestUSDC is ERC20 {
    constructor() ERC20("Local USDC Mock","mUSDC") { _mint(msg.sender,1_000_000 * 1e6); }
    function decimals() public pure override returns(uint8){return 6;}
}
contract Lottery is ReentrancyGuard {
    using SafeERC20 for IERC20;
    IERC20 public immutable token;
    IVRFCoordinator public immutable coordinator;
    bytes32 public immutable keyHash;
    uint256 public immutable subId;
    uint256 public immutable interval;
    uint256 public immutable fee;
    uint32 public immutable callbackGasLimit;
    uint16 public immutable confirmations;
    bool public immutable nativePayment;
    uint256 public deadline;
    uint256 public round=1;
    uint256 public pot;
    uint256 public requestId;
    bool public drawing;
    mapping(uint256=>mapping(uint256=>address)) private entrants;
    uint256 public entrantCount;
    mapping(address=>uint256) public winnings;
    event Entered(uint256 indexed round,address indexed entrant);
    event DrawRequested(uint256 indexed round,uint256 indexed requestId);
    event Winner(uint256 indexed round,address indexed winner,uint256 amount);
    constructor(IERC20 t,IVRFCoordinator c,bytes32 key,uint256 sub,uint256 duration,uint256 entryFee,uint32 gasLimit,uint16 conf,bool payNative) {
        require(address(t)!=address(0)&&address(c)!=address(0)&&duration>0&&entryFee>0&&gasLimit>0&&conf>0,"bad config");
        token=t; coordinator=c; keyHash=key; subId=sub; interval=duration; fee=entryFee; callbackGasLimit=gasLimit; confirmations=conf; nativePayment=payNative; deadline=block.timestamp+duration;
    }
    function enter() external nonReentrant {
        require(!drawing && block.timestamp<deadline,"closed");
        uint256 beforeBalance=token.balanceOf(address(this)); token.safeTransferFrom(msg.sender,address(this),fee);
        require(token.balanceOf(address(this))-beforeBalance==fee,"unsupported token");
        pot+=fee; entrants[round][entrantCount++]=msg.sender; emit Entered(round,msg.sender);
    }
    function eligible() public view returns(bool){return !drawing && block.timestamp>=deadline && entrantCount>0;}
    function checkUpkeep(bytes calldata) external view returns(bool,bytes memory){return (eligible(),bytes(""));}
    function performUpkeep(bytes calldata) external nonReentrant {
        require(eligible(),"not ready"); drawing=true;
        bytes memory extraArgs=abi.encodeWithSelector(bytes4(keccak256("VRF ExtraArgsV1")),nativePayment);
        requestId=coordinator.requestRandomWords(IVRFCoordinator.RandomWordsRequest(keyHash,subId,confirmations,callbackGasLimit,1,extraArgs));
        emit DrawRequested(round,requestId);
    }
    // No token transfer or unbounded loop in the VRF callback.
    function rawFulfillRandomWords(uint256 id,uint256[] calldata words) external {
        require(msg.sender==address(coordinator),"only coordinator");
        if(!drawing || id!=requestId || words.length==0) return;
        address winner=entrants[round][words[0]%entrantCount]; uint256 award=pot;
        winnings[winner]+=award; emit Winner(round,winner,award);
        entrantCount=0; pot=0; drawing=false; requestId=0; round++; deadline=block.timestamp+interval;
    }
    function reopenEmptyRound() external { require(!drawing && entrantCount==0 && block.timestamp>=deadline,"not empty"); deadline=block.timestamp+interval; round++; }
    function claim() external nonReentrant { uint256 amount=winnings[msg.sender]; require(amount>0,"nothing to claim"); winnings[msg.sender]=0; token.safeTransfer(msg.sender,amount); }
}
contract MockVRF is IVRFCoordinator {
    uint256 public lastId;
    mapping(uint256=>address) public consumers;
    function requestRandomWords(RandomWordsRequest calldata) external returns(uint256 id){id=++lastId; consumers[id]=msg.sender;}
    function fulfill(uint256 id,uint256 word) external {address c=consumers[id]; require(c!=address(0)); delete consumers[id]; uint256[] memory words=new uint256[](1); words[0]=word; Lottery(c).rawFulfillRandomWords(id,words);}
}
