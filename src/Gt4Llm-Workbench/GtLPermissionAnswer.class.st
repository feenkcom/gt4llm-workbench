"
I am the answer chosen for a pending permission request: the request ({{gtClass:GtLPendingPermission}}) and the id of the chosen option.

The Requests page hands me to the Answer the agent operation, whose step ({{gtClass:GtLAnswerAgentAction}}) keeps only my literals: the run's launch id, the driver source that carries me (driverSource), and my print as the answer. The run mode evaluates that source in the agent image, where it answers the ACP driver of the run that asked ({{gtMethod:GtLAcpRunMode>>#answerLaunch:driverSource:answer:in:}}); a request that is no longer pending, or a run that has ended, fails the step with the reason.
"
Class {
	#name : 'GtLPermissionAnswer',
	#superclass : 'Object',
	#instVars : [
		'permission',
		'optionId'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLPermissionAnswer class >> permission: aPendingPermission optionId: anOptionId [
	^ self new setPermission: aPendingPermission optionId: anOptionId
]

{ #category : 'accessing' }
GtLPermissionAnswer >> driverSource [
	"The source of my answer for the ACP session driver of the agent image: literals only, as the control channel takes them."

	^ GtLAcpSessionDriver
		answerPermissionSource: self requestId
		with: optionId
		of: self launchId
]

{ #category : 'accessing' }
GtLPermissionAnswer >> launchId [
	^ permission launchId
]

{ #category : 'accessing' }
GtLPermissionAnswer >> optionId [
	^ optionId
]

{ #category : 'accessing' }
GtLPermissionAnswer >> optionName [
	^ permission nameOfOption: optionId
]

{ #category : 'accessing' }
GtLPermissionAnswer >> permission [
	^ permission
]

{ #category : 'printing' }
GtLPermissionAnswer >> printOn: aStream [
	aStream
		nextPutAll: self optionName;
		nextPutAll: ' for ';
		nextPutAll: (permission title ifEmpty: [ 'a tool call' ])
]

{ #category : 'accessing' }
GtLPermissionAnswer >> requestId [
	^ permission requestId
]

{ #category : 'initialization' }
GtLPermissionAnswer >> setPermission: aPendingPermission optionId: anOptionId [
	permission := aPendingPermission.
	optionId := anOptionId
]
