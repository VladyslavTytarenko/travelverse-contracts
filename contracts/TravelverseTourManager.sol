// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract TravelverseTourManager is Ownable {
    using Strings for uint256;

    struct PointOfInterest {
        bytes32 uuid;
        string name;
    }

    struct UserProgress {
        mapping(bytes32 => bool) visitedPointOfInterests;
        bytes32[] visitedPointOfInterestUuids;
        uint256 visitedCount;
        bool completed;
        bool exists;
    }

    string public name;
    uint public tourId;
    uint256 public completionThreshold;
    uint public usersCount = 0;

    bytes32[] private pointOfInterestUuids;
    mapping(bytes32 => PointOfInterest) private pointOfInterests;

    mapping(bytes32 => UserProgress) private userProgress;

    event PointOfInterestVisited(bytes32 indexed emailHash, bytes32 pointOfInterestUuid);
    event TourCompleted(bytes32 indexed emailHash);
    event TourNotCompleted(bytes32 indexed emailHash);
    event PointOfInterestAdded(string name, bytes32 uuid);
    event PointOfInterestRemoved(bytes32 uuid);

    constructor(
        string memory _name,
        uint _tourId,
        PointOfInterest[] memory _pointOfInterests,
        address _admin,
        uint256 _completionThreshold
    ) Ownable(_admin) {
        name = _name;
        tourId = _tourId;
        for (uint256 i = 0; i < _pointOfInterests.length; ) {
            pointOfInterests[_pointOfInterests[i].uuid] = _pointOfInterests[i];
            pointOfInterestUuids.push(_pointOfInterests[i].uuid);
            unchecked { i++; }
        }
        if (_completionThreshold > 0) {
            completionThreshold = _completionThreshold;
        } else {
            completionThreshold = _pointOfInterests.length;
        }
    }

    function changeOwner(address _newOwner) public onlyOwner {
        require(_newOwner != address(0), "New owner cannot be zero address");
        _transferOwnership(_newOwner);
    }

    function visitPointOfInterest(string memory _email, bytes32 _pointOfInterestUuid, bool _checkTourCompletion) public onlyOwner {
        bytes32 emailHash = getEmailHash(_email);
        require(isPointOfInterestExists(_pointOfInterestUuid), "Point of Interest not exists");
        require(!userProgress[emailHash].visitedPointOfInterests[_pointOfInterestUuid], "Point of interest already visited");

        if (!userProgress[emailHash].exists) {
            userProgress[emailHash].exists = true;
            usersCount++;
        }

        userProgress[emailHash].visitedPointOfInterests[_pointOfInterestUuid] = true;
        userProgress[emailHash].visitedPointOfInterestUuids.push(_pointOfInterestUuid);
        userProgress[emailHash].visitedCount++;

        emit PointOfInterestVisited(emailHash, _pointOfInterestUuid);

        if (_checkTourCompletion && isTourCanBeCompleted(emailHash)) {
            userProgress[emailHash].completed = true;
            emit TourCompleted(emailHash);
        }
    }

    function completeTour(string memory _email) public onlyOwner {
        bytes32 emailHash = getEmailHash(_email);
        require(userProgress[emailHash].exists, "User has not started the tour");
        require(!userProgress[emailHash].completed, "Tour already completed");

        if (isTourCanBeCompleted(emailHash)) {
            userProgress[emailHash].completed = true;
            emit TourCompleted(emailHash);
        } else {
            emit TourNotCompleted(emailHash);
        }
    }

    function addPointOfInterest(string memory _name, bytes32 _uuid) public onlyOwner {
        require(!isPointOfInterestExists(_uuid), "Point of Interest already exists");
        pointOfInterests[_uuid] = PointOfInterest(_uuid, _name);
        pointOfInterestUuids.push(_uuid);
        emit PointOfInterestAdded(_name, _uuid);
    }

    function removePointOfInterest(bytes32 _uuid) public onlyOwner {
        require(isPointOfInterestExists(_uuid), "Point of Interest does not exist");

        uint256 indexToRemove = getPointOfInterestIndex(_uuid);
        pointOfInterestUuids[indexToRemove] = pointOfInterestUuids[pointOfInterestUuids.length - 1];
        pointOfInterestUuids.pop();

        delete pointOfInterests[_uuid];

        emit PointOfInterestRemoved(_uuid);
    }

    function getPointOfInterestIndex(bytes32 _uuid) internal view returns (uint256) {
        for (uint256 i = 0; i < pointOfInterestUuids.length; ) {
            if (pointOfInterestUuids[i] == _uuid) {
                return i;
            }
            unchecked { i++; }
        }
        revert("Point of Interest not found");
    }

    function isPointOfInterestExists(bytes32 _pointOfInterest) internal view returns (bool) {
        return pointOfInterests[_pointOfInterest].uuid != bytes32(0);
    }

    function isTourCanBeCompleted(bytes32 emailHash) internal view returns (bool) {
        return userProgress[emailHash].visitedCount >= completionThreshold;
    }

    function getVisitedPoints(string memory _email) public view returns (PointOfInterest[] memory) {
        bytes32 emailHash = getEmailHash(_email);
        uint visitedCount = userProgress[emailHash].visitedCount;
        PointOfInterest[] memory visitedPoints = new PointOfInterest[](visitedCount);

        for (uint i = 0; i < visitedCount; ) {
            bytes32 pointOfInterestUuid = userProgress[emailHash].visitedPointOfInterestUuids[i];
            visitedPoints[i] = pointOfInterests[pointOfInterestUuid];
            unchecked { i++; }
        }

        return visitedPoints;
    }

    function getAllPointOfInterests() public view returns (PointOfInterest[] memory) {
        uint pointOfInterestsCount = pointOfInterestUuids.length;
        PointOfInterest[] memory points = new PointOfInterest[](pointOfInterestsCount);

        for (uint i = 0; i < pointOfInterestsCount; ) {
            bytes32 pointOfInterestUuid = pointOfInterestUuids[i];
            points[i] = pointOfInterests[pointOfInterestUuid];
            unchecked { i++; }
        }

        return points;
    }

    function hasVisitedPointOfInterest(string memory _email, bytes32 _pointOfInterestUuid) public view returns (bool) {
        require(isPointOfInterestExists(_pointOfInterestUuid), "Point of Interest does not exist");
        bytes32 emailHash = getEmailHash(_email);
        return userProgress[emailHash].visitedPointOfInterests[_pointOfInterestUuid];
    }

    function isTourCompleted(string memory _email) public view returns (bool) {
        bytes32 emailHash = getEmailHash(_email);
        return userProgress[emailHash].completed;
    }

    function getEmailHash (string memory _email) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_email));
    }
}
