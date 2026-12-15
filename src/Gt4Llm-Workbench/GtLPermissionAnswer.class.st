"
I am the answer to a pending permission request: the request and the id of the chosen option. I am the argument of the Answer permission operation; I say which driver message carries me (driverSelector, driverMessage) and the launch mode sends it to the run whose request was listed.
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
