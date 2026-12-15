"
I am a conversation of a Codex home: its id, its title (from session_index.jsonl), its rollout sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl, the folder its session_meta recorded as its cwd and when it was updated. Create does not import me: the new work session's first run resumes me by id in the new agent folder (codex resume <id> -C <folder>, checked live), and Codex keeps appending to my rollout in the Codex home (GtLCodexAgentKind>>#importConversation:into:).
"
Class {
	#name : 'GtLCodexConversationToContinue',
	#superclass : 'GtLConversationToContinue',
	#instVars : [
		'codexHome'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexConversationToContinue class >> fromStoredSession: aStoredSession codexHome: aDirectory [
	"aStoredSession is gt4llm's GtLACPCodexStoredSession; its recorded folder is a disk reference, so only its path is kept. A session the index does not date is dated by its start."

	^ self new
		setId: aStoredSession sessionId
			title: aStoredSession title
			transcript: (aStoredSession file ifNotNil: [ :aFile | aFile fullName ])
			directory: (aStoredSession directory
					ifNotNil: [ :aFolder | aFolder fullName ])
			updatedAt: (aStoredSession updatedAt ifNil: [ aStoredSession createdAt ]);
		setCodexHome: aDirectory fullName;
		yourself
]

{ #category : 'instance creation' }
GtLCodexConversationToContinue class >> id: anId codexHome: aDirectory [
	"A pasted id that has no rollout in aDirectory: validation says so."

	^ self new
		setId: anId
			title: nil
			transcript: nil
			directory: nil
			updatedAt: nil;
		setCodexHome: aDirectory fullName;
		yourself
]

{ #category : 'persistence' }
GtLCodexConversationToContinue class >> jsonType [
	^ 'codexHomeConversation'
]

{ #category : 'accessing' }
GtLCodexConversationToContinue >> agentKindType [
	^ GtLCodexAgentKind jsonType
]

{ #category : 'accessing' }
GtLCodexConversationToContinue >> agentName [
	^ 'Codex'
]

{ #category : 'accessing' }
GtLCodexConversationToContinue >> codexHome [
	^ codexHome
]

{ #category : 'validating' }
GtLCodexConversationToContinue >> notesFor: aRequest [
	| theNotes aHome |
	theNotes := OrderedCollection new.
	theNotes
		add: 'Create brings nothing into the agent folder: the first run resumes the conversation with codex resume '
				, conversationId
				, ' there, and Codex appends to its rollout in the Codex home'.
	aHome := aRequest continuableConversations
			ifNotNil: [ :theConversations | theConversations codexHome fullName ].
	(aHome notNil and: [ aHome ~= codexHome ])
		ifTrue: [ theNotes
				add: 'the conversation is in the Codex home ' , codexHome
						, ', and this session uses ' , aHome , ': codex resume looks for it there' ].
	^ theNotes asArray
]

{ #category : 'views' }
GtLCodexConversationToContinue >> overviewRows [
	^ super overviewRows
		, {GtLWorkSessionOverviewRow
					label: 'Codex home'
					text: codexHome
					object: [ codexHome ifNotNil: [ self fileAt: codexHome ] ].
				GtLWorkSessionOverviewRow
					label: 'Rollout'
					text: transcript
					object: [ transcript ifNotNil: [ self fileAt: transcript ] ].
				GtLWorkSessionOverviewRow
					label: 'Recorded folder'
					text: self recordedFolderText
					object: [ directory ifNotNil: [ self fileAt: directory ] ].
				GtLWorkSessionOverviewRow
					label: 'Updated'
					text: self updatedText
					object: [ updatedAt ]}
]

{ #category : 'converting' }
GtLCodexConversationToContinue >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	codexHome := self string: 'codexHome' in: aDictionary.
	self readTranscriptAndFolderFrom: aDictionary
]

{ #category : 'initialization' }
GtLCodexConversationToContinue >> setCodexHome: aPath [
	codexHome := aPath
]

{ #category : 'validating' }
GtLCodexConversationToContinue >> transcriptProblemsIn: aLayout [
	(self class isConversationId: (conversationId ifNil: [ '' ]))
		ifFalse: [ ^ {'a conversation id has only letters, digits and -: '
					, conversationId printString} ].
	transcript
		ifNil: [ ^ {'the Codex home ' , codexHome , ' has no rollout of the conversation '
					, conversationId} ].
	(self transcriptFileIn: aLayout) exists
		ifFalse: [ ^ {'the rollout of the conversation is gone: ' , transcript} ].
	^ #()
]

{ #category : 'converting' }
GtLCodexConversationToContinue >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	codexHome ifNotNil: [ aDictionary at: 'codexHome' put: codexHome ].
	self writeTranscriptAndFolderTo: aDictionary
]
