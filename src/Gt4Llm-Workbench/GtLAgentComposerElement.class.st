"
I am the composer under a work session's chat, as the ACP chat has one: a prompt editor and Send (also Cmd+Enter), which continues the current conversation when the work session allows it, or else starts a new one (GtLWorkSession>>#agentLaunchChoices); the other launches are small buttons beside it. When no launch is allowed, Send is disabled and I say why.
"
Class {
	#name : 'GtLAgentComposerElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'editor',
		'sendButton',
		'otherChoices',
		'reasonLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAgentComposerElement >> editor [
	^ editor

]

{ #category : 'initialization' }
GtLAgentComposerElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
		padding: (BlInsets all: 5);
		margin: (BlInsets
				top: 8
				bottom: 4
				left: 2
				right: 2);
		background: Color white;
		addAptitude: BrGlamorousFocusableShadowAptitude new;
		id: #'chat-composer'.
	editor := BrEditor new
			id: #'chat-input';
			aptitude: BrGlamorousRegularEditorAptitude new;
			hMatchParent;
			vFitContentLimited;
			constraintsDo: [ :c | c maxHeight: 160 ];
			padding: (BlInsets all: 5);
			text: ''.
	editor
		addShortcut: (BrEditorShortcut new
				name: 'Send';
				description: 'Send the prompt to the agent';
				combination: BlKeyCombination primaryReturn;
				performBlock: [ :anEditor | self send ];
				yourself).
	sendButton := BrButton new
			id: #'chat-send';
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			beSmallSize;
			icon: BrGlamorousVectorIcons accept;
			label: 'Send';
			action: [ self send ].
	otherChoices := BrToolbar new
			aptitude: BrGlamorousToolbarAptitude new;
			fitContent.
	reasonLabel := BrLabel new
			id: #'chat-send-refusal';
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 11;
					foreground: Color gray);
			margin: (BlInsets left: 8);
			constraintsDo: [ :c | c linear vertical alignCenter ];
			text: ''.
	self
		addChildren: {editor.
				BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					addChildren: {sendButton.
							otherChoices.
							reasonLabel}}
]

{ #category : 'actions' }
GtLAgentComposerElement >> launch: anAgentLaunch [
	"Send needs a prompt; the typed prompt stays when the launch is refused, so it is not lost."

	| aPrompt anOperation |
	aPrompt := self prompt trimBoth.
	aPrompt ifEmpty: [ ^ nil ].
	anOperation := workSession launch: (anAgentLaunch withPrompt: aPrompt).
	(anOperation notNil and: [ anOperation isRefused ]) ifFalse: [ editor text: '' ].
	^ anOperation

]

{ #category : 'updating' }
GtLAgentComposerElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateChoices ]

]

{ #category : 'accessing' }
GtLAgentComposerElement >> otherChoiceIds [
	^ otherChoices items collect: [ :each | each id asSymbol ]

]

{ #category : 'accessing' }
GtLAgentComposerElement >> prompt [
	^ editor text asString

]

{ #category : 'accessing' }
GtLAgentComposerElement >> reasonText [
	^ reasonLabel text asString

]

{ #category : 'accessing' }
GtLAgentComposerElement >> refusalText [
	"Why the current conversation cannot be continued now, in a few words."

	^ (workSession actions
		detect: [ :each | each key = #resumeAgent ]
		ifFound: [ :anAction | anAction shortRefusalReason ]
		ifNone: [ nil ]) ifNil: [ 'no agent launch now' ]

]

{ #category : 'actions' }
GtLAgentComposerElement >> send [
	^ self sendChoice ifNotNil: [ :aChoice | self launch: aChoice ]

]

{ #category : 'accessing' }
GtLAgentComposerElement >> sendButton [
	^ sendButton

]

{ #category : 'accessing' }
GtLAgentComposerElement >> sendChoice [
	^ workSession promptLaunch
]

{ #category : 'updating' }
GtLAgentComposerElement >> updateChoices [
	| aChoice |
	aChoice := self sendChoice.
	otherChoices removeAllItems.
	workSession agentLaunchChoices
		do: [ :each | 
			(aChoice notNil and: [ each id = aChoice id ])
				ifFalse: [ otherChoices
						addItem: (BrButton new
								aptitude: BrGlamorousButtonWithLabelAptitude new;
								beSmallSize;
								label: each label;
								id: ('chat-' , each id) asSymbol;
								action: [ self launch: each ]) ] ].
	aChoice
		ifNil: [ sendButton
				disable;
				label: 'Send'.
			reasonLabel text: self refusalText ]
		ifNotNil: [ sendButton
				enable;
				label: aChoice label.
			reasonLabel text: '' ]

]

{ #category : 'accessing' }
GtLAgentComposerElement >> workSession: aWorkSession [
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self updateChoices

]
