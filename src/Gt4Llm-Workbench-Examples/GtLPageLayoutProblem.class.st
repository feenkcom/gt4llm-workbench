"
I am a snippet of a Lepiter page that breaks the layout {{gtClass:GtLPageLayoutCheck}} checks, with the reason.

I print as the title of the page, the start of the snippet and the reason, so a failing example says where to look; the check's Problems view opens my snippet.
"
Class {
	#name : 'GtLPageLayoutProblem',
	#superclass : 'Object',
	#instVars : [
		'snippet',
		'reason'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLPageLayoutProblem class >> snippet: aSnippet reason: aString [
	^ self new setSnippet: aSnippet reason: aString
]

{ #category : 'accessing' }
GtLPageLayoutProblem >> page [
	^ snippet page
]

{ #category : 'accessing' }
GtLPageLayoutProblem >> pageTitle [
	^ self page ifNil: [ '' ] ifNotNil: [ :aPage | aPage title ]
]

{ #category : 'printing' }
GtLPageLayoutProblem >> printOn: aStream [
	aStream
		nextPutAll: self pageTitle;
		nextPutAll: ': ';
		print: self snippetStart;
		nextPutAll: ': ';
		nextPutAll: reason
]

{ #category : 'accessing' }
GtLPageLayoutProblem >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLPageLayoutProblem >> setSnippet: aSnippet reason: aString [
	snippet := aSnippet.
	reason := aString
]

{ #category : 'accessing' }
GtLPageLayoutProblem >> snippet [
	^ snippet
]

{ #category : 'accessing' }
GtLPageLayoutProblem >> snippetStart [
	"The first line of the snippet, cut at 60 characters."

	| aLine |
	aLine := snippet contentAsString lines
			ifEmpty: [ '' ]
			ifNotEmpty: [ :theLines | theLines first ].
	^ aLine size > 60 ifTrue: [ (aLine first: 60) , '…' ] ifFalse: [ aLine ]
]
