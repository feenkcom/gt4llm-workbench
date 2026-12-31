"
I check that Lepiter pages are written in the fine-grained layout of the workbench's pages: every heading is a text snippet that holds only the heading; the content of its section is the children of that snippet, a sub-heading nested under its heading the same way; a paragraph, a list or a code is a snippet of its own (a one-sentence lead-in stays with its list), and a list with an item of more than one sentence, a sub-list or a continuation is one snippet per item; an introduction before the first heading stays at the top level.

My {{gtMethod:GtLPageLayoutCheck>>#problems}} name each snippet out of place and why ({{gtClass:GtLPageLayoutProblem}}): a heading with more text, a snippet with several paragraphs, a list of two items or more with a sub-list or a continued item in one snippet, content or a sub-heading that follows its heading instead of being its child, a heading inside the section of a heading of its level or a lower one, children of a snippet that is not a heading, a heading without a section. A heading is what Lepiter parses as one ({{gtMethod:GtLPageLayoutCheck>>#headingLevelOf:}}), so a # line of a fenced code block is none; a blank line followed by an indented line continues a list item. Whether an item has more than one sentence I leave to the reader. My Problems view lists the problems and opens the snippet, my Pages view counts them per page.

{{gtMethod:GtLWorkbenchRepositoryExamples>>#workbenchPagesNestEachSectionUnderItsHeading}} runs me on the workbench's pages, and {{gtMethod:GtLWorkbenchRepositoryExamples>>#aFlatPageNamesEachMisplacedSnippetAndWhy}} shows every problem I find.

{{gtExample:GtLWorkbenchRepositoryExamples>>#aFlatPageNamesEachMisplacedSnippetAndWhy|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLPageLayoutCheck',
	#superclass : 'Object',
	#instVars : [
		'pages',
		'problems'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLPageLayoutCheck class >> pages: aCollection [
	^ self new setPages: aCollection
]

{ #category : 'checking' }
GtLPageLayoutCheck >> addProblemsInside: aContent ofHeadingLevel: aLevel to: theProblems [
	"aLevel is the level of aContent's heading, 0 for the page or a snippet that is not a heading. aHeading is the last heading among the children seen so far: what follows it belongs to its section."

	| aHeading |
	aHeading := nil.
	aContent
		childrenDo: [ :aSnippet | 
			(self
				reasonsAgainst: aSnippet
				after: aHeading
				inside: aLevel)
				do: [ :aReason | theProblems add: (GtLPageLayoutProblem snippet: aSnippet reason: aReason) ].
			(self headingLevelOf: aSnippet) > 0 ifTrue: [ aHeading := aSnippet ].
			self
				addProblemsInside: aSnippet
				ofHeadingLevel: (self headingLevelOf: aSnippet)
				to: theProblems ]
]

{ #category : 'views' }
GtLPageLayoutCheck >> gtPagesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Pages';
		priority: 10;
		question: 'Which pages were checked, and how many problems has each?';
		items: [ pages ];
		column: 'Page' text: [ :each | each title ];
		column: 'Problems'
			text: [ :each | (self problems count: [ :aProblem | aProblem page == each ]) printString ]
			width: 80
]

{ #category : 'views' }
GtLPageLayoutCheck >> gtProblemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Problems';
		priority: 5;
		question: 'Which snippets of the pages break the layout of headings and sections, and why?';
		items: [ self problems ];
		column: 'Page'
			text: [ :each | each pageTitle ]
			width: 220;
		column: 'Snippet'
			text: [ :each | each snippetStart ]
			width: 260;
		column: 'Problem' text: [ :each | each reason ];
		send: [ :each | each snippet ]
]

{ #category : 'checking' }
GtLPageLayoutCheck >> headingLevelOf: aSnippet [
	"The level of the heading a text snippet starts with, as Lepiter parses it (GtLInstructionsPage class>>#headingLevelOf:), 0 for a snippet that starts with none."

	(aSnippet isKindOf: LeTextSnippet) ifFalse: [ ^ 0 ].
	^ GtLInstructionsPage headingLevelOf: aSnippet string
]

{ #category : 'printing' }
GtLPageLayoutCheck >> headingOf: aSnippet [
	^ aSnippet string lines first printString
]

{ #category : 'checking' }
GtLPageLayoutCheck >> holdsAListToCut: aSnippet [
	"A list of two items or more, one of which has a sub-list or a continuation line (an indented line after its first): such a list is one snippet per item. Whether an item has more than one sentence is left to the reader."

	| theLines isInFence anItemCount isContinued |
	(aSnippet isKindOf: LeTextSnippet) ifFalse: [ ^ false ].
	theLines := aSnippet string lines.
	isInFence := false.
	anItemCount := 0.
	isContinued := false.
	theLines
		do: [ :aLine | 
			(aLine trimLeft beginsWith: '```') ifTrue: [ isInFence := isInFence not ].
			isInFence
				ifFalse: [ (aLine matchesRegex: '([-*+]|\d+\.) .*')
						ifTrue: [ anItemCount := anItemCount + 1 ]
						ifFalse: [ (anItemCount > 0
								and: [ aLine notEmpty
										and: [ aLine first isSeparator and: [ aLine isAllSeparators not ] ] ])
								ifTrue: [ isContinued := true ] ] ] ].
	^ anItemCount > 1 and: [ isContinued ]
]

{ #category : 'checking' }
GtLPageLayoutCheck >> holdsMoreThanAHeading: aSnippet [
	"A heading as Lepiter parses it, with other text than blank lines: a line of a fenced code block is no heading."

	| theParts |
	(aSnippet isKindOf: LeTextSnippet) ifFalse: [ ^ false ].
	theParts := aSnippet ast parts.
	^ (theParts anySatisfy: [ :each | each isKindOf: LeHeaderNode ])
		and: [ theParts
				anySatisfy: [ :each | (each isKindOf: LeHeaderNode) not and: [ each source isAllSeparators not ] ] ]
]

{ #category : 'checking' }
GtLPageLayoutCheck >> holdsSeveralParagraphs: aSnippet [
	"A blank line outside a fenced code block ends a paragraph, unless an indented line follows it: that continues the item of a list."

	| theLines isInFence |
	(aSnippet isKindOf: LeTextSnippet) ifFalse: [ ^ false ].
	theLines := aSnippet string trimBoth lines.
	isInFence := false.
	theLines
		doWithIndex: [ :aLine :anIndex | 
			(aLine trimLeft beginsWith: '```') ifTrue: [ isInFence := isInFence not ].
			(isInFence not
				and: [ aLine isAllSeparators
						and: [ anIndex < theLines size
								and: [ (theLines at: anIndex + 1) notEmpty
										and: [ (theLines at: anIndex + 1) first isSeparator not ] ] ] ])
				ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'accessing' }
GtLPageLayoutCheck >> pages [
	^ pages
]

{ #category : 'printing' }
GtLPageLayoutCheck >> printOn: aStream [
	aStream
		nextPutAll: 'Page layout of ';
		print: pages size;
		nextPutAll: (pages size = 1 ifTrue: [ ' page: ' ] ifFalse: [ ' pages: ' ]);
		print: self problems size;
		nextPutAll: (self problems size = 1 ifTrue: [ ' problem' ] ifFalse: [ ' problems' ])
]

{ #category : 'accessing' }
GtLPageLayoutCheck >> problems [
	^ problems
		ifNil: [ problems := pages flatCollect: [ :aPage | self problemsOf: aPage ] ]
]

{ #category : 'checking' }
GtLPageLayoutCheck >> problemsOf: aPage [
	| theProblems |
	theProblems := OrderedCollection new.
	self
		addProblemsInside: aPage
		ofHeadingLevel: 0
		to: theProblems.
	^ theProblems asArray
]

{ #category : 'checking' }
GtLPageLayoutCheck >> reasonsAgainst: aSnippet after: aHeadingOrNil inside: aLevel [
	| theReasons aSnippetLevel |
	theReasons := OrderedCollection new.
	aSnippetLevel := self headingLevelOf: aSnippet.
	(self holdsMoreThanAHeading: aSnippet)
		ifTrue: [ theReasons add: 'holds a heading and more: a heading is a snippet of its own' ]
		ifFalse: [ (self holdsSeveralParagraphs: aSnippet)
				ifTrue: [ theReasons add: 'holds several paragraphs: each is a snippet of its own' ] ].
	(self holdsAListToCut: aSnippet)
		ifTrue: [ theReasons
				add: 'holds a list with a sub-list or a continued item: each item is a snippet of its own' ].
	aHeadingOrNil
		ifNotNil: [ aSnippetLevel = 0
				ifTrue: [ theReasons
						add: 'follows the heading ' , (self headingOf: aHeadingOrNil)
								, ' instead of being its child' ].
			aSnippetLevel > (self headingLevelOf: aHeadingOrNil)
				ifTrue: [ theReasons
						add: 'a sub-heading that follows the heading ' , (self headingOf: aHeadingOrNil)
								, ' instead of being its child' ] ].
	(aLevel > 0 and: [ aSnippetLevel between: 1 and: aLevel ])
		ifTrue: [ theReasons
				add: 'a heading of level ' , aSnippetLevel printString
						, ' inside the section of a heading of level ' , aLevel printString ].
	(aSnippetLevel > 0
		and: [ (self holdsMoreThanAHeading: aSnippet) not and: [ aSnippet childrenCount = 0 ] ])
		ifTrue: [ theReasons add: 'a heading without a section' ].
	(aSnippetLevel = 0 and: [ aSnippet childrenCount > 0 ])
		ifTrue: [ theReasons add: 'has children but is not a heading' ].
	^ theReasons
]

{ #category : 'initialization' }
GtLPageLayoutCheck >> setPages: aCollection [
	pages := aCollection asArray.
	problems := nil
]
