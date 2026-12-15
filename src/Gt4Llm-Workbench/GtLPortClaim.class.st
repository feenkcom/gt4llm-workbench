"
I am one port that one work session holds on to, with the reason: bound by its image, reserved for a start, or recorded in its session.json (a stopped or read-only work session). GtLPortAllocator>>#claims lists me; new ports skip the claims of other work sessions, and the allocator's Ports view shows a port that two work sessions claim as shared.
"
Class {
	#name : 'GtLPortClaim',
	#superclass : 'Object',
	#instVars : [
		'port',
		'kind',
		'workSessionName',
		'reason'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLPortClaim class >> port: aPort kind: aKind workSessionName: aName reason: aSymbol [
	^ self new
		setPort: aPort
		kind: aKind
		workSessionName: aName
		reason: aSymbol
]

{ #category : 'accessing' }
GtLPortClaim >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLPortClaim >> port [
	^ port
]

{ #category : 'printing' }
GtLPortClaim >> printOn: aStream [
	aStream
		print: port;
		nextPutAll: ' ';
		nextPutAll: workSessionName;
		nextPutAll: ': ';
		nextPutAll: self reasonText
]

{ #category : 'accessing' }
GtLPortClaim >> reason [
	^ reason
]

{ #category : 'printing' }
GtLPortClaim >> reasonText [
	reason = #bound ifTrue: [ ^ 'bound by its image' ].
	reason = #reserved ifTrue: [ ^ 'reserved for a start' ].
	^ 'recorded in its session.json'
]

{ #category : 'initialization' }
GtLPortClaim >> setPort: aPort kind: aKind workSessionName: aName reason: aSymbol [
	port := aPort.
	kind := aKind.
	workSessionName := aName.
	reason := aSymbol
]

{ #category : 'accessing' }
GtLPortClaim >> workSessionName [
	^ workSessionName
]
