"
I am the conversations of one Codex home that a new Codex work session can continue: the top-level sessions gt4llm's GtLACPCodexSessionStore finds in its rollouts and session_index.jsonl (no sub-agents), each a GtLCodexConversationToContinue; what the store could not read is a read problem. A pasted id is found by the name of its rollout (GtLCodexHome>>#rolloutOf:).
"
Class {
	#name : 'GtLCodexHomeConversations',
	#superclass : 'GtLAgentConversationStore',
	#instVars : [
		'codexHome'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexHomeConversations class >> workbench: aWorkbench codexHome: aDirectory [
	^ self new setWorkbench: aWorkbench codexHome: aDirectory
]

{ #category : 'accessing' }
GtLCodexHomeConversations >> codexHome [
	^ codexHome
]

{ #category : 'private' }
GtLCodexHomeConversations >> conversationOf: aStoredSession [
	^ (GtLCodexConversationToContinue
		fromStoredSession: aStoredSession
		codexHome: codexHome)
		noteRecordedFolderIn: workbench layout;
		yourself
]

{ #category : 'accessing' }
GtLCodexHomeConversations >> conversationWithId: anId [
	"Found by the name of its rollout, with its title from the index, without reading the other rollouts."

	| aHome aRollout aStore |
	aHome := GtLCodexHome on: codexHome.
	aRollout := aHome rolloutOf: anId.
	aRollout
		ifNil: [ ^ GtLCodexConversationToContinue id: anId codexHome: codexHome ].
	aStore := GtLACPCodexSessionStore on: codexHome.
	aHome readRollout: aRollout into: aStore.
	(codexHome / 'session_index.jsonl') isFile
		ifTrue: [ aStore readIndex: codexHome / 'session_index.jsonl' ].
	^ self conversationOf: (aStore sessionWithId: anId)
]

{ #category : 'reading' }
GtLCodexHomeConversations >> readConversationsNoting: theProblems [
	"The store reads each rollout and index line on its own and keeps what it could not read as issues."

	| aStore |
	aStore := (GtLCodexHome on: codexHome) sessionStore.
	aStore issues
		do: [ :each | 
			theProblems
				add: (each file ifNil: [ codexHome ]) fullName
						, (each lineNumber ifNil: [ '' ] ifNotNil: [ :aLine | ':' , aLine printString ])
						, ': ' , each description ].
	^ aStore sessions collect: [ :each | self conversationOf: each ]
]

{ #category : 'initialization' }
GtLCodexHomeConversations >> setWorkbench: aWorkbench codexHome: aDirectory [
	self setWorkbench: aWorkbench.
	codexHome := aDirectory
]

{ #category : 'printing' }
GtLCodexHomeConversations >> sourceText [
	^ 'the Codex home ' , codexHome fullName
]
