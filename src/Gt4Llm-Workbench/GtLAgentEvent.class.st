"
I am one thing the agent reported during a run, in agent-neutral words: #started, #prompted, #turnEnded, #needsPermission, #conversationEnded, #ended, or #unknown.

Most events come from the hook records that the workbench's hooks write into the registry folder. The run's agent kind reads each record into an event ({{gtMethod:GtLAgentKind>>#eventFromRecordFile:}}). An ACP run's prompts and turn ends become events too. A run consumes me ({{gtMethod:GtLAgentRun>>#consume:}}).

What I carry depends on my kind. A start can carry the transcript path and, when the identity is captured, the conversation id. A turn end can carry the agent's last answer. A #prompted event can carry its prompt, when the record says it. #conversationEnded means that the agent ended its conversation but goes on in the same run, as Claude Code does after /clear. Only the latest event of a run is persisted with the run, and without its answer, which the run keeps itself.
"
Class {
	#name : 'GtLAgentEvent',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'launchId',
		'kind',
		'time',
		'data',
		'detail',
		'answer',
		'transcriptPath',
		'conversationId'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'record files' }
GtLAgentEvent class >> dataOfFile: aFile [
	^ [ (GtLAtomicFile on: aFile) readJson ]
		on: Error
		do: [ :anError | Dictionary new ]
]

{ #category : 'record files' }
GtLAgentEvent class >> epochOfFile: aFile [
	^ ((aFile basename substrings: '.') third copyUpTo: $-) asInteger
]

{ #category : 'instance creation' }
GtLAgentEvent class >> fromDictionary: aDictionary launchId: aString [
	aDictionary ifNil: [ ^ nil ].
	^ (self
		launchId: aString
		kind: (aDictionary at: 'kind' ifAbsent: [ #unknown ]) asSymbol
		time: ((aDictionary at: 'time' ifAbsent: [ nil ])
				ifNotNil: [ :aTime | DateAndTime fromString: aTime ]))
		detail: (aDictionary at: 'detail' ifAbsent: [ nil ]);
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'record files' }
GtLAgentEvent class >> hookNameOfFile: aFile [
	^ (aFile basename substrings: '.') second
]

{ #category : 'record files' }
GtLAgentEvent class >> isRecordFile: aFile [
	"The record files the workbench's hook command writes, named as GtLImageContract class>>hookRecordFormat says."

	^ aFile extension = 'json' and: [ (aFile basename substrings: '.') size = 4 ]
]

{ #category : 'instance creation' }
GtLAgentEvent class >> launchId: aString kind: aSymbol time: aDateAndTime [
	^ self new
		setLaunchId: aString
		kind: aSymbol
		time: aDateAndTime
		data: Dictionary new
]

{ #category : 'record files' }
GtLAgentEvent class >> launchIdOfFile: aFile [
	^ (aFile basename substrings: '.') first
]

{ #category : 'accessing' }
GtLAgentEvent >> answer [
	"The agent's last answer when a turn ended (the completion signal)."

	^ answer
]

{ #category : 'accessing' }
GtLAgentEvent >> answer: aString [
	answer := aString
]

{ #category : 'converting' }
GtLAgentEvent >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLAgentEvent >> conversationId [
	"The conversation id the agent reported (captured identity mode)."

	^ conversationId
]

{ #category : 'accessing' }
GtLAgentEvent >> conversationId: aString [
	conversationId := aString
]

{ #category : 'accessing' }
GtLAgentEvent >> data [
	^ data
]

{ #category : 'accessing' }
GtLAgentEvent >> data: aDictionary [
	data := aDictionary
]

{ #category : 'accessing' }
GtLAgentEvent >> detail [
	"The agent's word for the event: a notification type, an end reason."

	^ detail
]

{ #category : 'accessing' }
GtLAgentEvent >> detail: aString [
	detail := aString
]

{ #category : 'gt-extensions' }
GtLAgentEvent >> gtEventFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Event';
		priority: 10;
		question: 'What did the agent report, when, for which run, and what did the hook record say?';
		items: [ {'Kind' -> kind.
				'Run' -> launchId.
				'Time' -> time.
				'Detail' -> detail.
				'Answer' -> answer.
				'Prompt' -> self promptText.
				'Transcript path' -> transcriptPath.
				'Conversation id' -> conversationId.
				'Record data' -> data} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 130;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentEvent >> isConversationEnd [
	"Whether the agent ended its conversation but goes on in the same run, in a new conversation whose start follows (Claude Code's SessionEnd of a /clear)."

	^ kind = #conversationEnded
]

{ #category : 'testing' }
GtLAgentEvent >> isEnd [
	^ kind = #ended
]

{ #category : 'testing' }
GtLAgentEvent >> isPermissionRequest [
	^ kind = #needsPermission
]

{ #category : 'testing' }
GtLAgentEvent >> isPrompted [
	^ kind = #prompted

]

{ #category : 'testing' }
GtLAgentEvent >> isStart [
	^ kind = #started
]

{ #category : 'testing' }
GtLAgentEvent >> isTurnEnd [
	^ kind = #turnEnded
]

{ #category : 'accessing' }
GtLAgentEvent >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLAgentEvent >> launchId [
	^ launchId
]

{ #category : 'printing' }
GtLAgentEvent >> printOn: aStream [
	aStream
		nextPutAll: kind;
		nextPutAll: ' of ';
		nextPutAll: launchId
]

{ #category : 'accessing' }
GtLAgentEvent >> promptText [
	"The prompt of a #prompted event, when its record or its sender says it."

	^ data ifNotNil: [ :aData | aData at: 'prompt' ifAbsent: [ nil ] ]
]

{ #category : 'initialization' }
GtLAgentEvent >> setLaunchId: aString kind: aSymbol time: aDateAndTime data: aDictionary [
	launchId := aString.
	kind := aSymbol.
	time := aDateAndTime.
	data := aDictionary
]

{ #category : 'accessing' }
GtLAgentEvent >> time [
	^ time
]

{ #category : 'accessing' }
GtLAgentEvent >> transcriptPath [
	^ transcriptPath
]

{ #category : 'accessing' }
GtLAgentEvent >> transcriptPath: aString [
	transcriptPath := aString
]

{ #category : 'converting' }
GtLAgentEvent >> writtenDictionary [
	^ OrderedDictionary new
		at: 'kind' put: kind;
		at: 'time' put: (time ifNotNil: [ time printString ]);
		at: 'detail' put: detail;
		yourself
]
