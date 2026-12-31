"
I am the Chat tab of a work session ({{gtMethod:GtLWorkSession>>#gtChatFor:}}): the conversation with its agent, above the composer that sends the agent a prompt ({{gtClass:GtLAgentComposerElement}}).

I show the conversation in one of two modes. The full chat ({{gtClass:GtLWorkSessionLiveChatElement}}) is gt4llm's chat element on the chat the current conversation's transcript grows ({{gtMethod:GtLWorkSession>>#sessionChat}}), with the prompts, answers and tool calls and the facts of the run ({{gtClass:GtLWorkSessionChatRun}}). The condensed chat ({{gtClass:GtLCondensedChatElement}}) is a bar per message by its length, on the same chat and run. The tab's Condensed toggle switches the mode.

Each mode is built once and keeps its scroll position while the other is shown; both follow what they show themselves, so the tab is never rebuilt. The tab makes its toggle again each time it is selected, and I set it to the mode I show ({{gtMethod:GtLWorkSessionChatElement class>>#showModeOfTheChatIn:in:}}).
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
	composer whenSent: [ self showTheEndOfTheChat ].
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
		ifNil: [ condensed := GtLCondensedChatElement new workSession: workSession ].
	self show: condensed
]

{ #category : 'modes' }
GtLWorkSessionChatElement >> showFull [
	full
		ifNil: [ full := GtLWorkSessionLiveChatElement new workSession: workSession ].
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

{ #category : 'actions' }
GtLWorkSessionChatElement >> showTheEndOfTheChat [
	"Shows the end of the full chat, when it is shown (GtLSessionChatElement>>#showTheEnd)."

	(modePane query // GtLWorkSessionLiveChatElement) all
		do: [ :each | each showTheEnd ]
]

{ #category : 'accessing' }
GtLWorkSessionChatElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	composer workSession: aWorkSession.
	self showFull

]
