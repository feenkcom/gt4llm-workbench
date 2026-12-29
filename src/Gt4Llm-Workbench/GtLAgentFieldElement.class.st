"
I am the field of the New session form for the settings of one agent kind; my subclasses are {{gtClass:GtLClaudeFieldElement}} and {{gtClass:GtLCodexFieldElement}}.

A coding agent kind ({{gtMethod:GtLCodingAgentKind>>#formSectionsFor:}}) shows me in two sections of the form: how the agent runs (its setup type, a choice while the workbench offers more than one, else one line that says what it is), and its Model section ({{gtMethod:GtLAgentFieldElement>>#settingsPane}}). Every choice edits the request through the agent kind's edits, so a script that sends the same edits makes the same request; after each edit, also a typed one, I ask the form to refresh ({{gtMethod:GtLAgentFieldElement>>#textEdited}}), since a typed folder or model changes what the other fields offer. The rest of the protocol is that of every field ({{gtClass:GtLRequestFieldElement}}).

A subclass builds its fields, refreshes them (refreshFields), and says the choice role of its setup types and how a setup choice edits the request (setupChoiceRole, useSetupChoice:).
"
Class {
	#name : 'GtLAgentFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'setupPane',
		'setupLine',
		'setupChoices',
		'shownSetupChoiceKeys',
		'settingsPane'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'updating' }
GtLAgentFieldElement >> enableChoices: aToggleGroup if: aBoolean [
	"Choices the setup type does not pass stay shown, greyed and not clickable."

	aToggleGroup opacity: (aBoolean ifTrue: [ 1 ] ifFalse: [ 0.4 ]).
	(aToggleGroup query // BrToggle) all do: [ :each | each enabled: aBoolean ]
]

{ #category : 'updating' }
GtLAgentFieldElement >> enableEditor: anEditor if: aBoolean [
	"A text the setup type does not pass stays shown, greyed and read-only."

	anEditor opacity: (aBoolean ifTrue: [ 1 ] ifFalse: [ 0.4 ]).
	aBoolean
		ifTrue: [ anEditor beEditable ]
		ifFalse: [ anEditor beReadOnlyWithSelection ]
]

{ #category : 'accessing' }
GtLAgentFieldElement >> idPrefix [
	"The start of my element ids (claude-setup, codex-model-text …)."

	^ self subclassResponsibility
]

{ #category : 'initialization' }
GtLAgentFieldElement >> initialize [
	super initialize.
	setupLine := self newSetupLine.
	setupPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChild: setupLine
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newCaption: aString [
	"An agent's captions are long and wrap in a narrow form."

	^ BrEditor new
		aptitude: GtLTextStyles hintCaptionAptitudeOfEditor;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets top: 6);
		text: aString
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newCaption: aString hint: aHint [
	^ BrEditor new
		aptitude: GtLTextStyles textAptitude;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets top: 6);
		text: (GtLTextStyles captionText: aString hint: aHint)
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newChoices: theTexts id: anId tooltipsOnSelect: aBlock [
	"One toggle per value -> {label. tooltip}, the tooltip shown when the pointer rests on it."

	| aGroup |
	aGroup := self
			newChoices: (theTexts
					collect: [ :each | each key asSymbol -> each value first ])
			id: anId
			onSelect: aBlock.
	theTexts
		do: [ :each | 
			(aGroup query // (anId , '-' , each key) asSymbol) anyOne
				addAptitude: (BrGlamorousWithExplicitTooltipAptitude
						content: [ BrVerticalPane new
								hExact: 320;
								vFitContent;
								padding: (BlInsets all: 6);
								addChild: (self newTooltipText: each value second) ]) ].
	^ aGroup
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newSetupLine [
	"The setup type's line, which wraps in a narrow form, so that a type the workbench does not offer is read whole."

	^ BrEditor new
		aptitude: GtLTextStyles textAptitude;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		id: (self idPrefix , '-setup-line') asSymbol;
		text: ''
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newTooltipText: aString [
	^ BrEditor new
		aptitude: GtLTextStyles textAptitude;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
]

{ #category : 'updating' }
GtLAgentFieldElement >> refreshFields [
	^ self subclassResponsibility
]

{ #category : 'updating' }
GtLAgentFieldElement >> refreshSetupChoices [
	"The setup types the workbench offers (the kind's setup types setting), built again when the offer changed. The workbench leaves out those offered only in examples unless it names them."

	| theChoices |
	theChoices := request offeredChoicesOf: self setupChoiceRole.
	(theChoices collect: [ :each | each key ]) asArray = shownSetupChoiceKeys
		ifTrue: [ ^ self ].
	shownSetupChoiceKeys := (theChoices collect: [ :each | each key ]) asArray.
	setupChoices ifNotNil: [ setupChoices removeFromParent ].
	setupChoices := self
			newChoices: theChoices
			id: (self idPrefix , '-setup') asSymbol
			onSelect: [ :aKey | self useSetupChoice: aKey ].
	setupPane addChild: setupChoices
]

{ #category : 'updating' }
GtLAgentFieldElement >> refreshSetupLineFor: aKind [
	"With one type offered, its line and no toggle; a type the workbench does not offer has its line, which says so, above the toggles of those it offers."

	| isOffered |
	isOffered := aKind setupTypeIsOfferedIn: request workbench.
	setupChoices
		visibility: (self visibleIf: (shownSetupChoiceKeys size > 1 or: [ isOffered not ])).
	setupLine text: (aKind setupTypeTextIn: request workbench).
	setupLine
		visibility: (self visibleIf: (shownSetupChoiceKeys size = 1 or: [ isOffered not ]))
]

{ #category : 'accessing' }
GtLAgentFieldElement >> settingsPane [
	"The agent's settings, which the form shows in a section of their own (Model), refreshed with my own fields."

	^ settingsPane
]

{ #category : 'accessing' }
GtLAgentFieldElement >> setupChoiceRole [
	"The choice role of my setup types (GtLWorkSessionRequest>>#offeredChoicesOf:)."

	^ self subclassResponsibility
]

{ #category : 'editing' }
GtLAgentFieldElement >> textEdited [
	"A typed value of an agent can change other parts of the form (the Claude folder changes the conversations searched): the form refreshes."

	self refreshForm
]

{ #category : 'editing' }
GtLAgentFieldElement >> useSetupChoice: aKey [
	^ self subclassResponsibility
]
