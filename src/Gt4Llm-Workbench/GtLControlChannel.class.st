"
I am the connection from the workbench image to one agent image, through which the workbench evaluates code in that image.

{{gtMethod:GtLControlChannel>>#evaluate:}} sends a source and answers a {{gtClass:GtLRemoteResult}}. The call runs in a protected process with a time-out, so a hanging image never blocks the caller: a time-out, an error here and a failure in the agent image are failed results, never a debugger. Inside an operation's step the call is traced in the step's record.

After connecting I read the agent image's folder and VM session id; {{gtMethod:GtLControlChannel>>#verifyIdentityFor:}} then checks that I reach the image of the work session's installation, and only a verified channel is used to ask the image anything ({{gtMethod:GtLWorkSessionImageController>>#mayAskTheImage}}). My kind ({{gtClass:GtLControlChannelKind}}) makes me; {{gtClass:GtLPharoLinkControlChannel}} is the one in use.
"
Class {
	#name : 'GtLControlChannel',
	#superclass : 'Object',
	#instVars : [
		'port',
		'remoteImageDirectory',
		'remoteVmSessionId',
		'lastError',
		'timeout',
		'state'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'connecting' }
GtLControlChannel >> close [
	"A channel that failed or timed out keeps that state: the monitor reports it."

	self releaseConnection.
	(self isConnected or: [ state = #connecting ])
		ifTrue: [ state := #disconnected ]
]

{ #category : 'connecting' }
GtLControlChannel >> connect [
	| aResult |
	state := #connecting.
	aResult := self
			within: [ self open.
				self primitiveEvaluate: GtLAgentImageStartup vmSessionAndImageDirectorySource ].
	aResult isSuccess
		ifFalse: [ lastError := aResult errorText.
			self releaseConnection.
			^ state := aResult isTimedOut ifTrue: [ #timedOut ] ifFalse: [ #failed ] ].
	remoteVmSessionId := aResult value copyUpTo: $|.
	remoteImageDirectory := aResult value copyAfter: $|.
	state := #connected
]

{ #category : 'evaluating' }
GtLControlChannel >> evaluate: aSourceString [
	| aRecord |
	self isConnected
		ifFalse: [ ^ GtLRemoteResult error: 'the control channel is ' , self state ].
	aRecord := GtLCurrentStepTrace value.
	aRecord ifNil: [ ^ self within: [ self primitiveEvaluate: aSourceString ] ].
	^ self traced: aSourceString in: aRecord
]

{ #category : 'gt-extensions' }
GtLControlChannel >> gtChannelFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Channel';
		priority: 10;
		question: 'Is the workbench image connected to the right agent image, and what went wrong last?';
		items: [ {'State' -> self state.
				'Port' -> port.
				'Remote image directory' -> remoteImageDirectory.
				'Remote VM session' -> remoteVmSessionId.
				'Timeout' -> self timeout.
				'Last error' -> lastError} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLControlChannel >> identityText [
	^ 'VM session ' , (remoteVmSessionId ifNil: [ '?' ]) , ' in '
		, (remoteImageDirectory ifNil: [ '?' ])
]

{ #category : 'testing' }
GtLControlChannel >> isConnected [
	^ #(#connected #verified #wrongImage) includes: self state
]

{ #category : 'testing' }
GtLControlChannel >> isImageOf: aWorkSession [
	^ aWorkSession installation notNil
		and: [ remoteImageDirectory = aWorkSession installation imageFile parent fullName ]
]

{ #category : 'testing' }
GtLControlChannel >> isSameVmSessionAs: aProcessIdentity [
	^ aProcessIdentity notNil
		and: [ remoteVmSessionId = aProcessIdentity vmSessionId ]
]

{ #category : 'testing' }
GtLControlChannel >> isTimedOut [
	^ self state = #timedOut
]

{ #category : 'testing' }
GtLControlChannel >> isVerified [
	^ self state = #verified
]

{ #category : 'accessing' }
GtLControlChannel >> lastError [
	^ lastError
]

{ #category : 'private' }
GtLControlChannel >> open [
	self subclassResponsibility
]

{ #category : 'accessing' }
GtLControlChannel >> port [
	^ port
]

{ #category : 'accessing' }
GtLControlChannel >> port: anInteger [
	port := anInteger
]

{ #category : 'private' }
GtLControlChannel >> primitiveEvaluate: aSourceString [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLControlChannel >> printOn: aStream [
	aStream
		nextPutAll: 'Control channel on ';
		print: port;
		space;
		nextPutAll: self state
]

{ #category : 'private' }
GtLControlChannel >> releaseConnection [
	self subclassResponsibility
]

{ #category : 'accessing' }
GtLControlChannel >> remoteImageDirectory [
	^ remoteImageDirectory
]

{ #category : 'accessing' }
GtLControlChannel >> remoteVmSessionId [
	^ remoteVmSessionId
]

{ #category : 'private' }
GtLControlChannel >> resultOf: aBlock [
	"PharoLink signals a failure in the remote image as a PharoLinkRemoteError, a Notification whose default action opens a debugger in this image."

	^ [ [ GtLRemoteResult value: aBlock value ]
		on: PharoLinkRemoteError
		do: [ :aRemoteFailure | 
			GtLRemoteResult
				error: 'failed in the image: '
						, (aRemoteFailure errorMessage ifNil: [ 'without a message' ]) asString ] ]
		on: Error
		do: [ :anError | GtLRemoteResult error: (anError messageText ifEmpty: [ anError description ]) ]
]

{ #category : 'accessing' }
GtLControlChannel >> state [
	^ state ifNil: [ #disconnected ]
]

{ #category : 'accessing' }
GtLControlChannel >> timeout [
	^ timeout ifNil: [ GtLWorkbenchSettings defaultChannelTimeout ]
]

{ #category : 'accessing' }
GtLControlChannel >> timeout: aDuration [
	timeout := aDuration
]

{ #category : 'evaluating' }
GtLControlChannel >> traced: aSourceString in: aStepRecord [
	| anEntry aStart aResult |
	anEntry := aStepRecord add: (GtLTraceRemoteCall source: aSourceString).
	aStart := aStepRecord now.
	aResult := self within: [ self primitiveEvaluate: aSourceString ].
	anEntry ended: aResult traceOutcome after: aStepRecord now - aStart.
	^ aResult
]

{ #category : 'connecting' }
GtLControlChannel >> verifyIdentityFor: aWorkSession [
	state := (self isImageOf: aWorkSession)
			ifTrue: [ #verified ]
			ifFalse: [ #wrongImage ].
	^ self isVerified
]

{ #category : 'evaluating' }
GtLControlChannel >> within: aBlock [
	"Runs aBlock in a protected process: a remote call that hangs must not block the caller longer than the timeout."

	| aSemaphore aResult aProcess |
	aSemaphore := Semaphore new.
	aProcess := [ aResult := self resultOf: aBlock.
		aSemaphore signal ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL control channel ' , port printString.
	(aSemaphore waitTimeoutMilliseconds: self timeout asMilliSeconds)
		ifTrue: [ GtLProcessTerminator terminate: aProcess.
			^ GtLRemoteResult timedOut ].
	^ aResult
]
