"
I am the work session tool: the tinted header above the work session's own views. The header follows the work session's changes; the views are its gtView methods.
"
Class {
	#name : 'GtLWorkSessionToolElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'header',
		'viewsContainer'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionToolElement >> header [
	^ header
]

{ #category : 'initialization' }
GtLWorkSessionToolElement >> initialize [
	super initialize.
	self matchParent.
	header := GtLWorkSessionHeaderElement new.
	viewsContainer := BrFrame new matchParent.
	self
		addChildren: {header.
				viewsContainer}
]

{ #category : 'initialization' }
GtLWorkSessionToolElement >> newViewsElement [
	| theViews |
	theViews := GtPhlowViewsCollector new
			fromObject: workSession;
			pragmaNames: #(#gtView);
			collect.
	GtPhlowUtility sortByPriority: theViews.
	^ (GtPhlowCompositeView new views: theViews)
		asElementDo: [ :anElement | anElement ]
]

{ #category : 'accessing' }
GtLWorkSessionToolElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionToolElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	header workSession: aWorkSession.
	viewsContainer
		removeChildren;
		addChild: self newViewsElement
]
