"
I am the field of the New session form for the settings of one agent kind; my subclasses are {{gtClass:GtLClaudeFieldElement}} and {{gtClass:GtLCodexFieldElement}}.

A coding agent kind ({{gtMethod:GtLCodingAgentKind>>#formSectionsFor:}}) shows me in two sections of the form: how the agent runs (its setup type, a choice while the workbench offers more than one, else one line that says what it is), and its Model section ({{gtMethod:GtLAgentFieldElement>>#settingsPane}}). Every choice edits the request through the agent kind's edits, so a script that sends the same edits makes the same request; after each edit I ask the form to validate and refresh. The form refreshes me from the request with {{gtMethod:GtLAgentFieldElement>>#refreshFor:}}; while I refresh, my choices edit nothing.

A subclass builds its fields, refreshes them (refreshFields), and says the choice role of its setup types and how a setup choice edits the request (setupChoiceRole, useSetupChoice:).
"
Class {
	#name : 'GtLAgentFieldElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'request',
		'onChange',
		'suppressed',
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

{ #category : 'instance creation' }
GtLAgentFieldElement class >> onChange: aBlock [
	^ self new setOnChange: aBlock
]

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
	suppressed := false.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 4.
	setupLine := self newSetupLine.
	setupPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChild: setupLine
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newCaption: aString [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				bold;
				fontSize: 12);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets top: 6);
		text: aString
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newCaption: aString hint: aHint [
	"A short caption in bold with the rule of its field as a grey hint, as the form's own captions (GtLWorkSessionRequestElement class>>#captionText:hint:)."

	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new fontSize: 12);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets top: 6);
		text: (GtLWorkSessionRequestElement captionText: aString hint: aHint)
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newChoices: theChoices id: anId onSelect: aBlock [
	^ GtLFormChoices
		toggleGroupOf: theChoices
		id: anId
		onSelect: [ :aKey | 
			suppressed
				ifFalse: [ aBlock value: aKey.
					self settingChanged ] ]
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
GtLAgentFieldElement >> newEditor: anId onChange: aBlock [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: anId;
			text: ''.
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | 
			suppressed
				ifFalse: [ aBlock value: anEditor text asString trimBoth.
					self settingChanged ] ].
	^ anEditor
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newNote: anId [
	"A grey note that wraps in a narrow form; gone while it is empty."

	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				fontSize: 11;
				foreground: Color gray);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		id: anId;
		visibility: BlVisibility gone;
		text: ''
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newRowWith: theElements [
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		cellSpacing: 6;
		addChildren: theElements
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newSetupLine [
	"The setup type's line, which wraps in a narrow form, so that a type the workbench does not offer is read whole."

	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new fontSize: 12);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		id: (self idPrefix , '-setup-line') asSymbol;
		text: ''
]

{ #category : 'initialization' }
GtLAgentFieldElement >> newTooltipText: aString [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new fontSize: 12);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
]

{ #category : 'updating' }
GtLAgentFieldElement >> note: aNote text: aString [
	"A note shows only while it says something."

	aNote text: aString.
	aNote visibility: (self visibleIf: aString notEmpty)
]

{ #category : 'updating' }
GtLAgentFieldElement >> refreshFields [
	^ self subclassResponsibility
]

{ #category : 'updating' }
GtLAgentFieldElement >> refreshFor: aRequest [
	request := aRequest.
	suppressed := true.
	[ self refreshFields ] ensure: [ suppressed := false ]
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

{ #category : 'updating' }
GtLAgentFieldElement >> select: aKey in: aToggleGroup [
	GtLFormChoices select: aKey in: aToggleGroup
]

{ #category : 'initialization' }
GtLAgentFieldElement >> setOnChange: aBlock [
	onChange := aBlock
]

{ #category : 'editing' }
GtLAgentFieldElement >> settingChanged [
	"The form validates and refreshes every field, me included."

	onChange value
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

{ #category : 'updating' }
GtLAgentFieldElement >> show: aString in: anEditor [
	"An editor being typed in keeps its text and cursor: the request holds what it shows, trimmed."

	anEditor text asString trimBoth = aString ifFalse: [ anEditor text: aString ]
]

{ #category : 'editing' }
GtLAgentFieldElement >> useSetupChoice: aKey [
	^ self subclassResponsibility
]

{ #category : 'updating' }
GtLAgentFieldElement >> visibleIf: aBoolean [
	^ aBoolean ifTrue: [ BlVisibility visible ] ifFalse: [ BlVisibility gone ]
]
