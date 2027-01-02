"
I am the composer under a work session's chat, as the ACP chat has one: a prompt editor and Send (also Cmd+Enter) that prompt the work session's agent.

Send goes to {{gtMethod:GtLWorkSession>>#promptLaunch}}: it continues the current conversation when the work session allows it, else it starts a new one; its label says which. The other launches the work session offers now in its run mode ({{gtMethod:GtLWorkSession>>#agentLaunchChoices}}, such as a new conversation on another MCP service of the agent image) are small buttons beside it, wrapped to another line when they do not fit, labelled with where they start the agent ({{gtMethod:GtLAgentLaunch>>#labelIn:}}); the same starts in the other run mode are in one dropdown after them ({{gtMethod:GtLAgentComposerElement>>#newRunModesButton}}), and one the other run mode refuses is disabled, with the reason as its tooltip. A send launches the agent as an operation of the work session ({{gtMethod:GtLWorkSession>>#launch:}}); the prompt is cleared unless the launch is refused, so a refused prompt is not lost. When no launch is allowed, Send is disabled and I say why and what unblocks it ({{gtMethod:GtLWorkSession>>#promptRefusalText}}), for example that the agent runs in its terminal. I follow the work session, so the choices change with its state.
"
Class {
	#name : 'GtLAgentComposerElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'editor',
		'sendButton',
		'otherChoices',
		'runModesButton',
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
	otherChoices := BrHorizontalFlow new
			hMatchParent;
			vFitContent.
	runModesButton := self newRunModesButton.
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

{ #category : 'instance creation' }
GtLAgentComposerElement >> newChoiceButtonFor: anAgentLaunch [
	"A start in another run mode that is refused is disabled, with the reason as its tooltip; a click in the dropdown closes it."

	| aButton |
	aButton := BrButton new
			aptitude: BrGlamorousButtonWithLabelAptitude new;
			beSmallSize;
			margin: (BlInsets
					top: 0
					left: 0
					bottom: 2
					right: 4);
			label: (anAgentLaunch labelIn: workSession);
			id: ('chat-' , anAgentLaunch id) asSymbol;
			action: [ :anElement | 
				anElement fireEvent: BrDropdownHideWish new.
				self launch: anAgentLaunch ].
	(anAgentLaunch runModeRefusalIn: workSession)
		ifNotNil: [ :aReason | 
			aButton
				disable;
				addAptitude: (BrGlamorousWithExplicitTooltipAptitude text: aReason) ].
	^ aButton
]

{ #category : 'instance creation' }
GtLAgentComposerElement >> newRunModeChoicesPane [
	^ BrVerticalPane new
		fitContent;
		padding: (BlInsets all: 5);
		id: #'chat-run-mode-choices';
		addChildren: (self runModeChoices collect: [ :each | self newChoiceButtonFor: each ])
]

{ #category : 'instance creation' }
GtLAgentComposerElement >> newRunModesButton [
	"One dropdown after the starts in the work session's run mode holds the starts in the other run modes, as the header has one beside its start button, so the composer keeps one button per start of its own run mode."

	^ BrButton new
		id: #'chat-run-modes';
		aptitude: BrGlamorousButtonWithIconAptitude
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAptitude - BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons downwards;
								yourself ]
						content: [ self newRunModeChoicesPane ]);
		icon: BrGlamorousVectorIcons downwards;
		label: 'Start in the other run mode';
		beSmallSize
]

{ #category : 'accessing' }
GtLAgentComposerElement >> otherChoiceIds [
	"The ids of the buttons beside Send, in the work session's run mode; the starts in the other run modes are runModeChoiceIds."

	^ (otherChoices children asArray copyWithout: runModesButton)
		collect: [ :each | each id asSymbol ]
]

{ #category : 'accessing' }
GtLAgentComposerElement >> ownChoices [
	"The starts beside Send: those in the work session's run mode other than Send's."

	| aChoice |
	aChoice := self sendChoice.
	^ workSession agentLaunchChoices
		reject: [ :each | 
			(each changesTheRunModeOf: workSession)
				or: [ aChoice notNil and: [ each id = aChoice id ] ] ]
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

{ #category : 'accessing' }
GtLAgentComposerElement >> runModeChoiceIds [
	"The ids of the buttons the dropdown of the other run modes shows."

	^ self runModeChoices collect: [ :each | ('chat-' , each id) asSymbol ]
]

{ #category : 'accessing' }
GtLAgentComposerElement >> runModeChoices [
	"The starts in the other run modes, in the dropdown after the starts in the work session's, in the order of those: the kind of Send's start first."

	| theChoices aChoice |
	theChoices := workSession agentLaunchChoices
			select: [ :each | each changesTheRunModeOf: workSession ].
	aChoice := self sendChoice ifNil: [ ^ theChoices ].
	^ (theChoices select: [ :each | each isContinuation = aChoice isContinuation ])
		, (theChoices reject: [ :each | each isContinuation = aChoice isContinuation ])
]

{ #category : 'accessing' }
GtLAgentComposerElement >> runModesButton [
	^ runModesButton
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
	"Send continues or starts a conversation in the work session's run mode, and its other starts there are buttons beside it, wrapped to another line when they do not fit; the starts in the other run modes are in one dropdown after them."

	| aChoice |
	aChoice := self sendChoice.
	otherChoices removeChildren.
	self ownChoices
		do: [ :each | otherChoices addChild: (self newChoiceButtonFor: each) ].
	self runModeChoices ifNotEmpty: [ otherChoices addChild: runModesButton ].
	otherChoices
		visibility: (otherChoices hasChildren
				ifTrue: [ BlVisibility visible ]
				ifFalse: [ BlVisibility gone ]).
	aChoice
		ifNil: [ sendButton
				disable;
				label: 'Send'.
			reasonLabel text: self refusalText ]
		ifNotNil: [ sendButton
				enable;
				label: (aChoice labelIn: workSession).
			reasonLabel text: '' ].
	reasonLabel
		visibility: (reasonLabel text isEmpty
				ifTrue: [ BlVisibility gone ]
				ifFalse: [ BlVisibility visible ])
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
