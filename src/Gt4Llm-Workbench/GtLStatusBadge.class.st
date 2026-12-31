"
I am the badge of a work session: one word that tells the user at once what the work session does and whether it needs them.

The header, the Sessions list and the Table show me.

My kinds ({{gtMethod:GtLStatusBadge class>>#all}}, my Statuses view) are Busy, Deleted, Not probed, Failed, Incomplete (a creation that was cancelled or interrupted), Not responding, Starting, Stopped, Agent unknown, Asked you, Working, Ready for input, Done and Idle, each with a reason: the words the badge does not say. I am derived from the work session's status ({{gtClass:GtLWorkSessionStatus}}) and the activity of its transcript (for the tool the agent runs, or a question it asks) by ordered rules ({{gtMethod:GtLStatusBadge class>>#rules}}): the first that matches wins ({{gtMethod:GtLWorkSession>>#statusBadge}}).

Each kind has a colour of its own, which no work session colour of the palette uses, and says which facts it is built from.
"
Class {
	#name : 'GtLStatusBadge',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'color',
		'builtFrom',
		'reason'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'statuses' }
GtLStatusBadge class >> agentUnknown [
	^ self
		key: #agentUnknown
		label: 'Agent unknown'
		color: '57534E'
		builtFrom: 'the image runs, but the monitor cannot tell whether the agent run is alive (its liveness is unknown)'
]

{ #category : 'accessing' }
GtLStatusBadge class >> all [
	"Each status once, in the order of the rules that derive them."

	| theStatuses |
	theStatuses := OrderedCollection new.
	self rules
		do: [ :aRule | 
			(theStatuses anySatisfy: [ :each | each key = aRule key key ])
				ifFalse: [ theStatuses add: aRule key ] ].
	^ theStatuses asArray
]

{ #category : 'statuses' }
GtLStatusBadge class >> asked [
	^ self
		key: #asked
		label: 'Asked you'
		color: 'B45309'
		builtFrom: 'an alive agent run that waits for a permission (Notification hook, ACP permission request, liveness) or runs a question tool (the transcript''s running tool, AskUserQuestion)'
]

{ #category : 'deriving' }
GtLStatusBadge class >> askedReasonOf: aStatus activity: anActivity [
	| aTool |
	aStatus agentState = #needsPermission
		ifTrue: [ ^ 'the agent waits for your permission' ].
	aStatus isAgentWorking ifFalse: [ ^ nil ].
	aTool := anActivity ifNotNil: [ anActivity currentTool ].
	^ (self questionToolNames includes: aTool)
		ifTrue: [ 'the agent asked you a question (' , aTool , ')' ]
]

{ #category : 'statuses' }
GtLStatusBadge class >> busy [
	^ self
		key: #busy
		label: 'Busy'
		color: '86198F'
		builtFrom: 'an operation of the workbench runs on the session (the current operation of the submissions)'
]

{ #category : 'deriving' }
GtLStatusBadge class >> crashReasonOf: aStatus [
	"An image that quit by itself is stopped, not failed."

	aStatus isImageAlive ifTrue: [ ^ nil ].
	^ aStatus probe crash
		ifNotNil: [ :anEnd | anEnd isCrash ifTrue: [ 'crashed: ' , anEnd reason ] ]
]

{ #category : 'statuses' }
GtLStatusBadge class >> deleted [
	^ self
		key: #deleted
		label: 'Deleted'
		color: '998877'
		builtFrom: 'the state is Deleted: a Delete of the work session passed its commit point (its folder went to the trash)'
]

{ #category : 'statuses' }
GtLStatusBadge class >> done [
	^ self
		key: #done
		label: 'Done'
		color: '134E4A'
		builtFrom: 'the image runs and the latest agent run ended (its end recorded by the monitor)'
]

{ #category : 'statuses' }
GtLStatusBadge class >> failed [
	^ self
		key: #failed
		label: 'Failed'
		color: '881337'
		builtFrom: 'the state is Descriptor problem, Startup failed, Conflict or Image down with the agent alive; or the image crashed (its crash facts); or the latest agent launch failed (its outcome)'
]

{ #category : 'deriving' }
GtLStatusBadge class >> failedStateKeys [
	^ #(#descriptorProblem #startupFailed #conflict #imageDownAgentAlive)
]

{ #category : 'deriving' }
GtLStatusBadge class >> failedStateReasonOf: aStatus [
	^ (self failedStateKeys includes: aStatus state key)
		ifTrue: [ aStatus state label , ': ' , aStatus reason ]
]

{ #category : 'deriving' }
GtLStatusBadge class >> fromStatus: aStatus activity: anActivity [
	"The first rule that answers a reason wins; the last rule always does."

	self rules
		do: [ :aRule | 
			(aRule value value: aStatus value: anActivity)
				ifNotNil: [ :aReason | ^ aRule key withReason: aReason ] ].
	^ self idle withReason: aStatus reason
]

{ #category : 'views' }
GtLStatusBadge class >> gtStatusesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Statuses';
		priority: 10;
		question: 'Which statuses can a work session show at a glance, in which reserved colour, and from which facts is each one built (the first that matches wins)?';
		items: [ self all ];
		column: 'Status'
			stencil: [ :each | GtLStatusBadgeElement new status: each ]
			width: 120;
		column: 'Built from' text: [ :each | each builtFrom ]
]

{ #category : 'statuses' }
GtLStatusBadge class >> idle [
	^ self
		key: #idle
		label: 'Idle'
		color: '64748B'
		builtFrom: 'the image runs and no agent run was started'
]

{ #category : 'statuses' }
GtLStatusBadge class >> incomplete [
	^ self
		key: #incomplete
		label: 'Incomplete'
		color: 'FACC15'
		builtFrom: 'the state is Incomplete: the installation is not complete, as after a creation that was cancelled or interrupted (the step it stopped at, when this workbench image ran it)'
]

{ #category : 'instance creation' }
GtLStatusBadge class >> key: aSymbol label: aString color: aHexString builtFrom: aDescription [
	^ self new
		setKey: aSymbol
		label: aString
		color: (Color fromHexString: aHexString)
		builtFrom: aDescription
]

{ #category : 'statuses' }
GtLStatusBadge class >> notResponding [
	^ self
		key: #notResponding
		label: 'Not responding'
		color: '1C1917'
		builtFrom: 'the state is Not responding: the image process is alive, but its pulse says its processes at priority 40 and below have not run'
]

{ #category : 'accessing' }
GtLStatusBadge class >> questionToolNames [
	^ #('AskUserQuestion')
]

{ #category : 'statuses' }
GtLStatusBadge class >> readyForInput [
	^ self
		key: #readyForInput
		label: 'Ready for input'
		color: '3F6212'
		builtFrom: 'an alive agent run that waits for your prompt: an ACP session that is not prompting, the end of a turn (Stop hook), or a run started without a prompt that has not been sent one yet'
]

{ #category : 'deriving' }
GtLStatusBadge class >> rules [
	"In the order of derivation, status -> a block that answers the reason when the status matches, else nil."

	^ {self busy
			-> [ :aStatus :anActivity | aStatus isBusy ifTrue: [ aStatus reason ] ].
		self deleted
			-> [ :aStatus :anActivity | aStatus state key = #deleted ifTrue: [ aStatus reason ] ].
		self unknown
			-> [ :aStatus :anActivity | aStatus probe isNil ifTrue: [ aStatus reason ] ].
		self failed -> [ :aStatus :anActivity | self failedStateReasonOf: aStatus ].
		self incomplete
			-> [ :aStatus :anActivity | aStatus state key = #incomplete ifTrue: [ aStatus reason ] ].
		self notResponding
			-> [ :aStatus :anActivity | aStatus state key = #unresponsive ifTrue: [ aStatus reason ] ].
		self starting
			-> [ :aStatus :anActivity | aStatus state key = #starting ifTrue: [ aStatus reason ] ].
		self failed -> [ :aStatus :anActivity | self crashReasonOf: aStatus ].
		self stopped
			-> [ :aStatus :anActivity | aStatus isImageAlive ifFalse: [ aStatus reason ] ].
		self agentUnknown
			-> [ :aStatus :anActivity | 
				aStatus agentState = #unknown
					ifTrue: [ 'the image runs; the monitor cannot tell whether the agent run is alive' ] ].
		self asked
			-> [ :aStatus :anActivity | self askedReasonOf: aStatus activity: anActivity ].
		self working
			-> [ :aStatus :anActivity | aStatus isAgentWorking ifTrue: [ self workingReasonOf: anActivity ] ].
		self readyForInput
			-> [ :aStatus :anActivity | aStatus agentState = #waitingForYou ifTrue: [ 'waiting for your prompt' ] ].
		self failed
			-> [ :aStatus :anActivity | aStatus agentState = #launchFailed ifTrue: [ 'the latest agent launch failed' ] ].
		self done
			-> [ :aStatus :anActivity | 
				aStatus agentState = #ended
					ifTrue: [ 'the agent run ended; the image still runs' ] ].
		self idle -> [ :aStatus :anActivity | 'no agent run was started' ]}
]

{ #category : 'statuses' }
GtLStatusBadge class >> starting [
	^ self
		key: #starting
		label: 'Starting'
		color: '0E7490'
		builtFrom: 'the state is Starting: the image process is alive and has not reported ready (its status file)'
]

{ #category : 'statuses' }
GtLStatusBadge class >> stopped [
	^ self
		key: #stopped
		label: 'Stopped'
		color: '9CA3AF'
		builtFrom: 'no image process and no alive agent run'
]

{ #category : 'statuses' }
GtLStatusBadge class >> unknown [
	^ self
		key: #unknown
		label: 'Not probed'
		color: 'D1D5DB'
		builtFrom: 'no facts yet: the monitor has not probed the session'
]

{ #category : 'statuses' }
GtLStatusBadge class >> working [
	^ self
		key: #working
		label: 'Working'
		color: '3730A3'
		builtFrom: 'an alive agent run whose latest event is not the end of a turn (prompt submitted, tool use; the transcript''s running tool; ACP prompting)'
]

{ #category : 'deriving' }
GtLStatusBadge class >> workingReasonOf: anActivity [
	"The badge says Working: the reason adds only the running tool."

	^ (anActivity ifNotNil: [ anActivity currentTool ])
		ifNil: [ '' ]
		ifNotNil: [ :aTool | 'running ' , (GtLSessionChatToolCall displayNameOf: aTool) ]
]

{ #category : 'comparing' }
GtLStatusBadge >> = anObject [
	^ self class = anObject class and: [ key = anObject key ]
]

{ #category : 'accessing' }
GtLStatusBadge >> builtFrom [
	^ builtFrom
]

{ #category : 'accessing' }
GtLStatusBadge >> color [
	^ color
]

{ #category : 'views' }
GtLStatusBadge >> gtStatusFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Status';
		priority: 10;
		question: 'What does this status say about the work session, why, and from which facts is it built?';
		items: [ {'Status' -> label.
				'Reason' -> reason.
				'Built from' -> builtFrom.
				'Colour' -> color} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 90;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each value ]
]

{ #category : 'comparing' }
GtLStatusBadge >> hash [
	^ key hash
]

{ #category : 'accessing' }
GtLStatusBadge >> key [
	^ key
]

{ #category : 'accessing' }
GtLStatusBadge >> label [
	^ label
]

{ #category : 'printing' }
GtLStatusBadge >> printOn: aStream [
	aStream nextPutAll: label.
	reason
		ifNotEmpty: [ aStream
				nextPutAll: ' · ';
				nextPutAll: reason ]
]

{ #category : 'accessing' }
GtLStatusBadge >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLStatusBadge >> setKey: aSymbol label: aString color: aColor builtFrom: aDescription [
	key := aSymbol.
	label := aString.
	color := aColor.
	builtFrom := aDescription.
	reason := ''
]

{ #category : 'initialization' }
GtLStatusBadge >> setReason: aString [
	reason := aString
]

{ #category : 'accessing' }
GtLStatusBadge >> textBesideReason: aText [
	"aText as a line beside my reason shows it: empty when my reason says it already (the running tool), so that the header and a list row say it once."

	^ (aText isEmptyOrNil or: [ aText = reason ]) ifTrue: [ '' ] ifFalse: [ aText ]
]

{ #category : 'accessing' }
GtLStatusBadge >> textColor [
	"Light badges get dark text, dark badges white text."

	^ color luminance > 0.5 ifTrue: [ Color black ] ifFalse: [ Color white ]
]

{ #category : 'copying' }
GtLStatusBadge >> withReason: aString [
	^ self copy setReason: aString
]
