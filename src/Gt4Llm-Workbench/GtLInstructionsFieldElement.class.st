"
I am the field of the Instructions section of the New session form: the instructions the agent gets, from a Lepiter page or, without one, from a text.

The page is named by its title: I say in which database it is, how many pages it links and which of them are not found, or that it does not exist yet, with Create page (from the text) or Open page. Under them the file the agent kind reads (CLAUDE.md, AGENTS.md) shows as Create writes it.
"
Class {
	#name : 'GtLInstructionsFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'pageEditor',
		'status',
		'openPageButton',
		'createPageButton',
		'textPane',
		'textEditor',
		'fileCaption',
		'preview'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLInstructionsFieldElement >> createInstructionsPage [
	| aPage |
	aPage := request createInstructionsPage.
	self refreshForm.
	^ aPage
]

{ #category : 'initialization' }
GtLInstructionsFieldElement >> initialize [
	super initialize.
	pageEditor := self
			newEditor: #instructionsPage
			onChange: [ :aString | request useInstructionsPage: aString ].
	status := BrEditor new
			aptitude: GtLTextStyles textAptitude;
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: #instructionsStatus;
			text: ''.
	openPageButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons inspect;
			label: 'Open page';
			id: #openInstructionsPage;
			action: [ self openInstructionsPage ].
	createPageButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons add;
			label: 'Create page';
			id: #createInstructionsPage;
			action: [ self createInstructionsPage ].
	textEditor := (self
			newEditor: #instructions
			onChange: [ :aString | request instructions: aString ])
			vFitContentLimited;
			constraintsDo: [ :c | c maxHeight: 220 ].
	textPane := self
			newPaneWith: {self
						newCaption: 'Text'
						hint: 'used while there is no page; Create page starts the page from it'.
					textEditor}.
	fileCaption := self newCaption: ''.
	preview := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithSelection;
			background: (Color gray alpha: 0.06);
			padding: (BlInsets all: 6);
			hMatchParent;
			vFitContentLimited;
			constraintsDo: [ :c | c maxHeight: 220 ];
			id: #instructionsFile;
			text: ''.
	self
		addChildren: {self newCaption: 'Lepiter page' hint: 'empty: the text below'.
				pageEditor.
				self
					newRowWith: {status.
							openPageButton.
							createPageButton}.
				textPane.
				fileCaption.
				preview}
]

{ #category : 'accessing' }
GtLInstructionsFieldElement >> linkedPageTitles [
	^ self linkedPageTitlesIn: request
]

{ #category : 'accessing' }
GtLInstructionsFieldElement >> linkedPageTitlesIn: aRequest [
	^ aRequest instructionsPart
		ifNil: [ #() ]
		ifNotNil: [ :aPart | (aPart resolvedIn: aRequest workbench lepiterDatabase) linkedPageTitles ]
]

{ #category : 'actions' }
GtLInstructionsFieldElement >> openInstructionsPage [
	"The form's request stays the workbench's draft, so the form opens again as it was."

	| aPage |
	aPage := request instructionsPage page.
	self phlow spawnObject: aPage.
	self fireEvent: BrDropdownHideWish new.
	^ aPage
]

{ #category : 'updating' }
GtLInstructionsFieldElement >> refreshFields [
	"The page's state and the file follow every change, also a typed one: the form refreshes me after each."

	| aPage aFileText |
	self show: (request instructionsPageTitle ifNil: [ '' ]) in: pageEditor.
	self show: request instructions in: textEditor.
	aPage := request instructionsPage.
	status text: self statusText.
	openPageButton
		visibility: (self visibleIf: (aPage notNil and: [ aPage exists ])).
	createPageButton
		visibility: (self visibleIf: (aPage notNil and: [ aPage exists not ])).
	textPane visibility: (self visibleIf: (aPage isNil or: [ aPage exists not ])).
	fileCaption
		text: (request draftSpec agentKind
				ifNil: [ 'Instructions file' ]
				ifNotNil: [ :aKind | aKind instructionsFileName , ', as Create writes it' ]).
	aFileText := request instructionsFileText.
	preview text asString = aFileText ifFalse: [ preview text: aFileText ]
]

{ #category : 'accessing' }
GtLInstructionsFieldElement >> statusString [
	^ status text asString
]

{ #category : 'accessing' }
GtLInstructionsFieldElement >> statusText [
	| aPage theMissing aText theTitles |
	aPage := request instructionsPage.
	aPage
		ifNil: [ ^ 'No page: the instructions are the text below.' asRopedText
				foreground: GtLTextStyles hintColor ].
	aPage exists
		ifFalse: [ ^ ('No page named so yet: Create page makes it from the text below, in '
				, aPage primaryDatabaseName , '.') asRopedText
				foreground: GtLTextStyles hintColor ].
	aText := ('In ' , aPage databaseName) asRopedText
			foreground: GtLTextStyles hintColor.
	theTitles := self linkedPageTitlesIn: request.
	theMissing := theTitles
			reject: [ :each | (aPage linkedPageNamed: each) notNil ].
	theTitles
		ifNotEmpty: [ aText
				append: ((' · links ' , theTitles size printString , ' pages') asRopedText
						foreground: GtLTextStyles hintColor) ].
	theMissing
		ifNotEmpty: [ aText
				append: ((' · not found: ' , (', ' join: theMissing)) asRopedText foreground: Color red) ].
	^ aText
]

{ #category : 'accessing' }
GtLInstructionsFieldElement >> summaryIn: aRequest [
	| aPage theTitles |
	aPage := aRequest instructionsPage.
	aPage
		ifNil: [ ^ aRequest instructions
				ifEmpty: [ 'none' ]
				ifNotEmpty: [ :aText | 'text, ' , aText lines size printString , ' lines' ] ].
	theTitles := self linkedPageTitlesIn: aRequest.
	^ 'page ' , aPage title
		, (aPage exists ifTrue: [ '' ] ifFalse: [ ' (not created yet: the text is used)' ])
		, (theTitles
				ifEmpty: [ '' ]
				ifNotEmpty: [ ' · links ' , theTitles size printString , ' pages' ])
]
