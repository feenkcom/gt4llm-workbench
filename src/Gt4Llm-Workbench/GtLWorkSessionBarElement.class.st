"
I am the thin vertical bar in a work session's own colour, at the start of its row or its header.

My colour says which work session it is (the marker colour of its {{gtClass:GtLWorkSessionAppearance}}), never its state, which the status badge ({{gtClass:GtLGlanceStatusBadgeElement}}) shows. The rows of the workbench's lists ({{gtClass:GtLWorkSessionRowElement}}), the work session header ({{gtClass:GtLWorkSessionHeaderElement}}) and the workbench's Table view use me.
"
Class {
	#name : 'GtLWorkSessionBarElement',
	#superclass : 'BlElement',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionBarElement >> appearance: anAppearance [
	self background: anAppearance marker
]

{ #category : 'accessing' }
GtLWorkSessionBarElement >> barColor [
	^ self background paint color
]

{ #category : 'initialization' }
GtLWorkSessionBarElement >> initialize [
	super initialize.
	self
		constraintsDo: [ :c | 
			c horizontal exact: 4.
			c vertical matchParent ];
		geometry: (BlRoundedRectangleGeometry cornerRadius: 2);
		margin: (BlInsets right: 8)
]
