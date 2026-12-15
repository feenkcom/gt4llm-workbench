"
I am the Chat tab of a work session: the full chat (GtLAgentTurnsElement) or the condensed chat (GtLCondensedChatElement), a bar per message by length, and under either the composer (GtLAgentComposerElement) that sends a prompt to the agent. The tab's Condensed toggle switches the mode; each mode is built once and keeps its scroll position and cache while the other is shown.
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

{ #category : 'initialization' }
GtLWorkSessionChatElement >> initialize [
	super initialize.
	self matchParent.
	modePane := BrFrame new matchParent.
	composer := GtLAgentComposerElement new.
	self
		addChildren: {modePane.
				composer}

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
	full ifNil: [ full := GtLAgentTurnsElement new workSession: workSession ].
	self show: full
]

{ #category : 'accessing' }
GtLWorkSessionChatElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	composer workSession: aWorkSession.
	self showFull

]
