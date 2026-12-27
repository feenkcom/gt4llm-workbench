Extension { #name : 'GtLWorkbenchRootFormElement' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchRootFormElement >> shownTexts [
	"What the form says, by part, for examples."

	^ Dictionary new
		at: #inUse put: inUseLabel text asString;
		at: #contents put: contentsLabel text asString;
		at: #note put: noteEditor text asString;
		at: #button put: button label asString;
		at: #result put: resultLabel text asString;
		yourself
]
