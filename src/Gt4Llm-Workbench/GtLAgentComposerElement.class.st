"
I am the composer under a work session's chat, as the ACP chat has one: a prompt editor and Send (also Cmd+Enter) that prompt the work session's agent.

Send goes to {{gtMethod:GtLWorkSession>>#promptLaunch}}: it continues the current conversation when the work session allows it, else it starts a new one; its label says which. The other launches the work session offers now ({{gtMethod:GtLWorkSession>>#agentLaunchChoices}}, such as a new conversation on another MCP service of the agent image) are small buttons beside it. A send launches the agent as an operation of the work session ({{gtMethod:GtLWorkSession>>#launch:}}); the prompt is cleared unless the launch is refused, so a refused prompt is not lost. When no launch is allowed, Send is disabled and I say why and what unblocks it ({{gtMethod:GtLWorkSession>>#promptRefusalText}}), for example that the agent runs in its terminal. I follow the work session, so the choices change with its state.
"
Class {
	#name : 'GtLAgentComposerElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'editor',
		'sendButton',
		'otherChoices',
		'reasonLabel',
		'updater',
		'whenSent'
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
	updater := GtLAnnouncementUpdater new element: self selector: #updateChoices.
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
	reasonLabel := BrEditor new
			id: #'chat-send-refusal';
			aptitude: (GtLTextStyles greyTextAptitudeOfSize: 11);
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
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
	"Send needs a prompt; the typed prompt stays when the launch is refused, so it is not lost. After a prompt was sent, my holder hears it (whenSent:): the Chat shows its end, so that it follows the turn the prompt starts, as the ACP chat does after a send."

	| aPrompt anOperation |
	aPrompt := self prompt trimBoth.
	aPrompt ifEmpty: [ ^ nil ].
	anOperation := workSession launch: (anAgentLaunch withPrompt: aPrompt).
	(anOperation notNil and: [ anOperation isRefused ])
		ifFalse: [ editor text: ''.
			whenSent ifNotNil: [ :aBlock | aBlock value ] ].
	^ anOperation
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
	"Why no prompt can be sent now, in full, and what unblocks it."

	^ workSession promptRefusalText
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
GtLAgentComposerElement >> whenSent: aBlock [
	"aBlock runs after a prompt was sent (launch:): the Chat that holds me shows its end with it (GtLWorkSessionChatElement>>#initialize)."

	whenSent := aBlock
]

{ #category : 'accessing' }
GtLAgentComposerElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	updater follow: aWorkSession announcer on: GtLWorkSessionChanged.
	self updateChoices
]
