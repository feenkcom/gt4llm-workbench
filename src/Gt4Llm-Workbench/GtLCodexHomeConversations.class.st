"
I am the conversations of one Codex home that a new Codex work session can continue.

They are the top-level sessions of its rollouts, without sub-agents, as gt4llm's {{gtClass:GtLCodexSessionStore}} reads them, with their titles from session_index.jsonl.

What the store cannot read (a rollout, a line of the index, a compressed rollout it does not decode, an invalid time) is a read problem, from the store's own issues and those of its sessions, and the others are listed. A pasted id is looked up by the name of its rollout without reading the others ({{gtMethod:GtLCodexHomeConversations>>#conversationWithId:}}). The workbench keeps one of me per Codex home ({{gtMethod:GtLCodexAgentKind>>#continuableConversationsFor:}}).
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
	"Found by the name of its rollout, with its title and update time from the index, without reading the other rollouts."

	^ self
		conversationOf: ((GtLCodexSessionStore on: codexHome)
				storedSessionWithId: anId
				ifAbsent: [ ^ GtLCodexConversationToContinue id: anId codexHome: codexHome ])
]

{ #category : 'reading' }
GtLCodexHomeConversations >> readConversationsNoting: theProblems [
	"I note what the store and its sessions could not read; a Codex session's issues come from its records, so no conversation is read."

	| aStore |
	aStore := (GtLCodexHome on: codexHome) sessionStore read.
	aStore issues , aStore sessionIssues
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
