"
I am the answer chosen for a pending permission request: the request ({{gtClass:GtLPendingPermission}}) and the id of the chosen option.

The Permissions page hands me to the Answer permission operation, whose step ({{gtClass:GtLAnswerAgentAction}}) keeps only my literals: the run's launch id, the driver message that carries me with its selector (driverMessage, driverSelector), and my print as the answer. The run mode sends that message to the agent image's ACP driver for the run that asked ({{gtMethod:GtLAcpLaunchMode>>#answerLaunch:driverMessage:selector:answer:in:}}); a request that is no longer pending, or a run that has ended, fails the step with the reason.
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

{ #category : 'driver' }
GtLPermissionAnswer >> driverMessage [
	"Literals only, as the control channel takes them."

	^ 'answerPermission: ' , self requestId storeString , ' with: '
		, optionId storeString , ' of: ' , self launchId printString
]

{ #category : 'driver' }
GtLPermissionAnswer >> driverSelector [
	^ #answerPermission:with:of:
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
