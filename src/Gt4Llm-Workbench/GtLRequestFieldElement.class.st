"
I am a field of the New session form ({{gtClass:GtLWorkSessionRequestElement}}): the elements of one part of a work session request, and the edits they make.

The form makes me with {{gtMethod:GtLRequestFieldElement class>>#on:}} and refreshes me from its request with {{gtMethod:GtLRequestFieldElement>>#refreshFor:}}; while I refresh, my editors and choices edit nothing. An edit changes the request through its own messages, so a script that sends them makes the same request; then I ask the form to validate (a typed text, {{gtMethod:GtLRequestFieldElement>>#textEdited}}) or to refresh every field (a choice, {{gtMethod:GtLRequestFieldElement>>#refreshForm}}). A field that is a section of the form sums up its part in one line ({{gtMethod:GtLRequestFieldElement>>#summaryIn:}}). My builders give every field the same editors, choices, captions and notes.
"
Class {
	#name : 'GtLRequestFieldElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'form',
		'request',
		'suppressed'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLRequestFieldElement class >> on: aForm [
	^ self new setForm: aForm
]

{ #category : 'accessing' }
GtLRequestFieldElement >> activatedChoiceIn: aToggleGroup [
	^ ((aToggleGroup query // BrToggle) all
		detect: [ :each | each isActivated ]
		ifNone: [ nil ]) ifNotNil: [ :aToggle | aToggle id asSymbol ]
]

{ #category : 'accessing' }
GtLRequestFieldElement >> form [
	^ form
]

{ #category : 'initialization' }
GtLRequestFieldElement >> initialize [
	super initialize.
	suppressed := false.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 4
]

{ #category : 'testing' }
GtLRequestFieldElement >> isShown: anElement [
	^ form isShown: anElement
]

{ #category : 'accessing' }
GtLRequestFieldElement >> labelOf: aChoice in: theChoices [
	^ (theChoices
		detect: [ :each | each key = aChoice ]
		ifNone: [ ^ aChoice asString ]) value
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newBox [
	"A bordered box for the values one choice needs, right under that choice."

	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 4;
		padding: (BlInsets
				top: 2
				left: 10
				bottom: 8
				right: 6);
		border: (BlBorder paint: Color veryLightGray width: 1)
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newButton: aLabel id: anId action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: aLabel;
		id: anId;
		action: aBlock
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newCaption: aString [
	^ (self newLabel: GtLTextStyles captionAptitude)
		text: aString;
		margin: (BlInsets top: 6)
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newCaption: aString hint: aHint [
	^ self newHintCaption text: (GtLTextStyles captionText: aString hint: aHint)
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newChoices: theChoices id: anId onSelect: aBlock [
	"Toggles named by anId and each choice's key (GtLFormChoices); a choice refreshes the form."

	^ GtLFormChoices
		toggleGroupOf: theChoices
		id: anId
		onSelect: [ :aKey | 
			suppressed
				ifFalse: [ aBlock value: aKey.
					self refreshForm ] ]
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newChoices: theChoices onSelect: aBlock [
	"Toggles named by the choice's key alone, as the form's first parts are (#profile, #newFolder …); a choice refreshes the form."

	^ BrToggleGroup new
		aptitude: BrGlamorousToggleGroupAptitude new;
		layout: BlFlowLayout horizontal;
		hMatchParent;
		vFitContent;
		margin: (BlInsets bottom: 4);
		addToggles: (theChoices
				collect: [ :aChoice | 
					BrToggle new
						aptitude: BrGlamorousToggleWithLabelAptitude new;
						label: aChoice value;
						id: aChoice key;
						when: BrToggleActivatedEvent
							do: [ :anEvent | 
								suppressed
									ifFalse: [ aBlock value: aChoice key.
										self refreshForm ] ] ])
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newEditor: anId onChange: aBlock [
	"aBlock gets the trimmed text of each typed change, then the form hears of it (textEdited)."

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
					self textEdited ] ].
	^ anEditor
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newHintCaption [
	"A caption whose text gives the bold and the grey parts itself (GtLTextStyles class>>#captionText:hint:)."

	^ (self newLabel: GtLTextStyles hintCaptionAptitude) margin: (BlInsets top: 6)
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newLabel: anAptitude [
	^ BrLabel new
		aptitude: anAptitude;
		hMatchParent;
		text: ''
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newNote: anId [
	"A grey note that wraps in a narrow form; gone while it is empty (note:text:)."

	^ BrEditor new
		aptitude: GtLTextStyles noteAptitude;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		id: anId;
		visibility: BlVisibility gone;
		text: ''
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newPaneWith: theElements [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 4;
		addChildren: theElements
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newRowWith: theElements [
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		cellSpacing: 6;
		addChildren: theElements
]

{ #category : 'initialization' }
GtLRequestFieldElement >> newWrappedText: aString [
	"A read-only grey text that wraps, for lines that may be longer than the form is wide."

	^ BrEditor new
		aptitude: GtLTextStyles hintAptitude;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
]

{ #category : 'updating' }
GtLRequestFieldElement >> note: aNote text: aString [
	"A note shows only while it says something."

	aNote text: aString.
	aNote visibility: (self visibleIf: aString notEmpty)
]

{ #category : 'updating' }
GtLRequestFieldElement >> refreshFields [
	"Shows the request; my editors and choices edit nothing meanwhile."

	^ self subclassResponsibility
]

{ #category : 'updating' }
GtLRequestFieldElement >> refreshFor: aRequest [
	request := aRequest.
	suppressed := true.
	[ self refreshFields ] ensure: [ suppressed := false ]
]

{ #category : 'editing' }
GtLRequestFieldElement >> refreshForm [
	"The form refreshes every field, me included, then validates."

	form refresh
]

{ #category : 'accessing' }
GtLRequestFieldElement >> request [
	^ request
]

{ #category : 'updating' }
GtLRequestFieldElement >> select: aKey in: aToggleGroup [
	"For toggles of newChoices:id:onSelect:."

	GtLFormChoices select: aKey in: aToggleGroup
]

{ #category : 'updating' }
GtLRequestFieldElement >> selectChoice: aKey in: aToggleGroup [
	"For toggles of newChoices:onSelect:, named by their key."

	(aToggleGroup query // BrToggle) all
		do: [ :each | each activated: each id asSymbol = aKey ]
]

{ #category : 'initialization' }
GtLRequestFieldElement >> setForm: aForm [
	form := aForm
]

{ #category : 'updating' }
GtLRequestFieldElement >> show: aString in: anEditor [
	"An editor being typed in keeps its text and cursor: the request holds what it shows, trimmed."

	anEditor text asString trimBoth = aString ifFalse: [ anEditor text: aString ]
]

{ #category : 'initialization' }
GtLRequestFieldElement >> showOnly: theOfferedChoices in: aToggleGroup prefix: aString [
	"The toggles are built before the request is known, one per registered class; those the workbench does not offer (GtLWorkbench>>#formChoicesUnder:) are hidden."

	| theOffered |
	theOffered := theOfferedChoices
			collect: [ :each | (aString , each key asString) asSymbol ]
			as: Set.
	(aToggleGroup query // BrToggle) all
		do: [ :each | each visibility: (self visibleIf: (theOffered includes: each id asSymbol)) ]
]

{ #category : 'accessing' }
GtLRequestFieldElement >> summaryIn: aRequest [
	"The one line that sums up my part of aRequest in the header of my section."

	^ self subclassResponsibility
]

{ #category : 'editing' }
GtLRequestFieldElement >> textEdited [
	"After a typed edit the form validates; it refreshes no field, so the editor being typed in keeps its cursor."

	self validateForm
]

{ #category : 'accessing' }
GtLRequestFieldElement >> toggle: aChoice in: aToggleGroup [
	^ (aToggleGroup query // BrToggle) all
		detect: [ :each | each id asSymbol = aChoice ]
]

{ #category : 'editing' }
GtLRequestFieldElement >> validateForm [
	form validate
]

{ #category : 'updating' }
GtLRequestFieldElement >> visibleIf: aBoolean [
	^ aBoolean ifTrue: [ BlVisibility visible ] ifFalse: [ BlVisibility gone ]
]
