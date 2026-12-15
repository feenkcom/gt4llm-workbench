"
I am a conversation of a Claude folder: its id, its title, its transcript projects/<slug>/<id>.jsonl, the folder it recorded as its cwd and what the list knew of it (whether that folder is deleted, when the transcript changed, its other copies). Create copies the latest transcript of my id, with its folder of sub-agents and tool results, into the project of the new agent folder (GtLClaudeCodeAgentKind>>#importConversation:into:); through ACP it renames the other copies to <id>.superseded-<time>.jsonl, and I record them. Nothing is deleted. My paths are text, resolved in the workbench's file system.
"
Class {
	#name : 'GtLClaudeConversationToContinue',
	#superclass : 'GtLConversationToContinue',
	#instVars : [
		'configDirectory',
		'otherTranscripts',
		'setAside'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeConversationToContinue class >> fromStoredSession: aStoredSession updatedAt: aDateAndTime configDirectory: aDirectory [
	"aStoredSession is gt4llm's GtLACPClaudeCodeStoredSession; its recorded folder is a disk reference, so only its path is kept."

	^ self new
		setId: aStoredSession sessionId
		title: aStoredSession title
		configDirectory: aDirectory fullName
		transcript: aStoredSession file fullName
		directory: (aStoredSession directory ifNotNil: [ :aFolder | aFolder fullName ])
		updatedAt: aDateAndTime
]

{ #category : 'instance creation' }
GtLClaudeConversationToContinue class >> id: anId configDirectory: aDirectory [
	"A pasted id whose transcript is not in aDirectory: validation says so."

	^ self new
		setId: anId
		title: nil
		configDirectory: aDirectory fullName
		transcript: nil
		directory: nil
		updatedAt: nil
]

{ #category : 'persistence' }
GtLClaudeConversationToContinue class >> jsonType [
	^ 'claudeFolderConversation'
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> agentKindType [
	^ GtLClaudeCodeAgentKind jsonType
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> agentName [
	^ 'Claude Code'
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> configDirectory [
	^ configDirectory
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> latestTranscriptFileIn: aLayout [
	"The copy Create brings in: the latest one at that time, whichever was listed or chosen."

	^ configDirectory
		ifNotNil: [ ((GtLClaudeFolder on: (aLayout fileAt: configDirectory))
				transcriptsOf: conversationId)
				ifEmpty: [ nil ]
				ifNotEmpty: [ :theFiles | theFiles first ] ]
]

{ #category : 'importing' }
GtLClaudeConversationToContinue >> noteCopiedFrom: aTranscript settingAside: thePairs [
	"Create's facts: the copy it took (the latest at that time) and the other copies it renamed, as from -> to paths."

	transcript := aTranscript fullName.
	setAside := thePairs asArray
]

{ #category : 'reading' }
GtLClaudeConversationToContinue >> noteOtherTranscripts: thePaths [
	otherTranscripts := thePaths asArray
]

{ #category : 'validating' }
GtLClaudeConversationToContinue >> notesFor: aRequest [
	| theNotes aFolder |
	theNotes := OrderedCollection new.
	self otherTranscripts
		ifNotEmpty: [ :thePaths | 
			theNotes
				add: thePaths size printString
						, (thePaths size = 1
								ifTrue: [ ' older copy of this conversation is' ]
								ifFalse: [ ' older copies of this conversation are' ])
						, ' in other projects of the Claude folder: Create copies the latest, '
						, transcript ].
	aFolder := aRequest continuableConversations
			ifNotNil: [ :theConversations | theConversations configDirectory fullName ].
	(aFolder notNil and: [ aFolder ~= configDirectory ])
		ifTrue: [ theNotes
				add: 'the conversation is in the Claude folder ' , configDirectory
						, ': Create copies it into ' , aFolder , ', the folder of this session' ].
	(aRequest setsAsideOtherTranscripts and: [ aFolder notNil ])
		ifTrue: [ theNotes
				add: 'through ACP, Create renames the other transcripts of this conversation in '
						, aFolder
						, ' to <id>.superseded-<time>.jsonl, each in its folder, so that the ACP tab replays the copy; nothing is deleted. Keep the other transcripts leaves them, and the tab may replay an older one' ].
	^ theNotes asArray
]

{ #category : 'testing' }
GtLClaudeConversationToContinue >> offersToKeepOtherTranscriptsIn: aRequest [
	^ aRequest settings launchModeOrNoAgent
		setsAsideOtherTranscriptsOfAContinuedConversation
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> otherTranscripts [
	"Older copies of this conversation in other projects of the Claude folder, as earlier work sessions that continued it left them."

	^ otherTranscripts ifNil: [ #() ]
]

{ #category : 'views' }
GtLClaudeConversationToContinue >> overviewRows [
	^ super overviewRows
		, {GtLWorkSessionOverviewRow
					label: 'Claude folder'
					text: configDirectory
					object: [ configDirectory ifNotNil: [ self fileAt: configDirectory ] ].
				GtLWorkSessionOverviewRow
					label: 'Transcript'
					text: transcript
					object: [ transcript ifNotNil: [ self fileAt: transcript ] ].
				GtLWorkSessionOverviewRow
					label: 'Recorded folder'
					text: self recordedFolderText
					object: [ directory ifNotNil: [ self fileAt: directory ] ].
				GtLWorkSessionOverviewRow
					label: 'Updated'
					text: self updatedText
					object: [ updatedAt ].
				GtLWorkSessionOverviewRow
					label: 'Other copies'
					text: self otherTranscripts size printString
					object: [ self otherTranscripts collect: [ :each | self fileAt: each ] ].
				GtLWorkSessionOverviewRow
					label: 'Set aside'
					text: self setAside size printString
					object: [ self setAside collect: [ :each | self fileAt: each value ] ]}
]

{ #category : 'converting' }
GtLClaudeConversationToContinue >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	configDirectory := self string: 'configDirectory' in: aDictionary.
	self readTranscriptAndFolderFrom: aDictionary.
	otherTranscripts := self strings: 'otherTranscripts' in: aDictionary.
	setAside := self setAsideIn: aDictionary
]

{ #category : 'accessing' }
GtLClaudeConversationToContinue >> setAside [
	"The other transcripts of this conversation that Create renamed to <id>.superseded-<time>.jsonl, as from -> to paths: the ACP adapter replays the first copy it finds."

	^ setAside ifNil: [ #() ]
]

{ #category : 'private' }
GtLClaudeConversationToContinue >> setAsideIn: aDictionary [
	^ (aDictionary at: 'setAside' ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			(aValue isArray
				and: [ aValue
						allSatisfy: [ :each | 
							each isDictionary
								and: [ (each at: 'transcript' ifAbsent: [ nil ]) isString
										and: [ (each at: 'renamedTo' ifAbsent: [ nil ]) isString ] ] ] ])
				ifTrue: [ aValue collect: [ :each | (each at: 'transcript') -> (each at: 'renamedTo') ] ]
				ifFalse: [ nil ] ]
]

{ #category : 'initialization' }
GtLClaudeConversationToContinue >> setId: anId title: aTitle configDirectory: aConfigPath transcript: aTranscriptPath directory: aDirectoryPath updatedAt: aDateAndTime [
	self
		setId: anId
		title: aTitle
		transcript: aTranscriptPath
		directory: aDirectoryPath
		updatedAt: aDateAndTime.
	configDirectory := aConfigPath
]

{ #category : 'validating' }
GtLClaudeConversationToContinue >> transcriptProblemsIn: aLayout [
	(self class isConversationId: (conversationId ifNil: [ '' ]))
		ifFalse: [ ^ {'a conversation id has only letters, digits and -: '
					, conversationId printString} ].
	transcript
		ifNil: [ ^ {'the Claude folder ' , configDirectory , ' has no conversation '
					, conversationId} ].
	(self transcriptFileIn: aLayout) exists
		ifFalse: [ ^ {'the transcript of the conversation is gone: ' , transcript} ].
	^ #()
]

{ #category : 'printing' }
GtLClaudeConversationToContinue >> transferText [
	^ super transferText
		, (self setAside
				ifEmpty: [ '' ]
				ifNotEmpty: [ :thePairs | 
					'; ' , thePairs size printString
						, (thePairs size = 1
								ifTrue: [ ' other copy renamed to ' ]
								ifFalse: [ ' other copies renamed to ' ])
						, '<id>.superseded-<time>.jsonl' ])
]

{ #category : 'converting' }
GtLClaudeConversationToContinue >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	configDirectory
		ifNotNil: [ aDictionary at: 'configDirectory' put: configDirectory ].
	self writeTranscriptAndFolderTo: aDictionary.
	self otherTranscripts
		ifNotEmpty: [ :thePaths | aDictionary at: 'otherTranscripts' put: thePaths asArray ].
	self setAside
		ifNotEmpty: [ :thePairs | 
			aDictionary
				at: 'setAside'
				put: (thePairs
						collect: [ :each | 
							OrderedDictionary new
								at: 'transcript' put: each key;
								at: 'renamedTo' put: each value;
								yourself ]) asArray ]
]
