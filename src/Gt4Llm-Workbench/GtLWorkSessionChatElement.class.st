"
I am the Chat tab of a work session ({{gtMethod:GtLWorkSession>>#gtChatFor:}}): the conversation with its agent, above the composer that sends the agent a prompt ({{gtClass:GtLAgentComposerElement}}).

I show the work session's chat model ({{gtMethod:GtLWorkSession>>#chat}}, a {{gtClass:GtLConversationChat}}) in one of two modes: the full chat ({{gtClass:GtLFullChatElement}}), with the prompts, answers and tool calls, or the condensed chat ({{gtClass:GtLCondensedChatElement}}), a bar per message by its length. The tab's Condensed toggle switches the mode.

Each mode is built once and keeps its scroll position while the other is shown; both follow the chat model themselves, so the tab is never rebuilt. The tab makes its toggle again each time it is selected, and I set it to the mode I show ({{gtMethod:GtLWorkSessionChatElement class>>#showModeOfTheChatIn:in:}}).
"
Class {
	#name : 'GtLWorkSessionChatElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'full',
		'condensed',
		'modePane',
		'composer'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'modes' }
GtLWorkSessionChatElement class >> showModeOfTheChatIn: aTab in: aToggle [
	"Sets the Condensed toggle of the Chat tab aTab to the mode its Chat shows, once the Chat is shown in the tab's group."

	aTab parentTabGroup ifNil: [ ^ self ].
	(aTab parentTabGroup query // GtLWorkSessionChatElement) all
		ifNotEmpty: [ :theChats | theChats first showModeIn: aToggle ]
]

{ #category : 'initialization' }
GtLWorkSessionChatElement >> initialize [
	super initialize.
	self matchParent.
	modePane := BrFrame new matchParent.
	composer := GtLAgentComposerElement new.
	self
		addChildren: {modePane.
				composer}.
	self
		when: BlElementAddedToSceneGraphEvent
		do: [ :anEvent | self enqueueTask: (BlTaskAction new action: [ self showModeInToggle ]) ]
]

{ #category : 'testing' }
GtLWorkSessionChatElement >> isCondensed [
	^ condensed notNil and: [ condensed parent == modePane ]

]

{ #category : 'private' }
GtLWorkSessionChatElement >> show: aModeElement [
	modePane children = {aModeElement} ifTrue: [ ^ self ].
	modePane
		removeChildren;
		addChild: aModeElement

]

{ #category : 'modes' }
GtLWorkSessionChatElement >> showCondensed [
	condensed
		ifNil: [ condensed := GtLCondensedChatElement new chat: workSession chat ].
	self show: condensed
]

{ #category : 'modes' }
GtLWorkSessionChatElement >> showFull [
	full ifNil: [ full := GtLFullChatElement new chat: workSession chat ].
	self show: full
]

{ #category : 'private' }
GtLWorkSessionChatElement >> showModeIn: aToggle [
	"Setting the toggle shows the same mode again, which does nothing."

	aToggle isActivated = self isCondensed
		ifFalse: [ aToggle activated: self isCondensed ]
]

{ #category : 'private' }
GtLWorkSessionChatElement >> showModeInToggle [
	"The tab makes its Condensed toggle again, deactivated, each time it is selected, while I keep my mode: the toggle is set to the mode I show, when it is there before me (else it sets itself, GtLWorkSession>>#gtChatFor:)."

	self
		allParentsDetect: [ :each | (each query // #'chat-condensed') isNotEmpty ]
		ifFound: [ :aParent | 
			(aParent query // #'chat-condensed') all
				do: [ :aToggle | self showModeIn: aToggle ] ]
		ifNone: [  ]
]

{ #category : 'accessing' }
GtLWorkSessionChatElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	composer workSession: aWorkSession.
	self showFull

]
