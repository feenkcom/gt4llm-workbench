"
I am the work session's own colour as a thin vertical bar at the start of a row or a header: I say which work session, never its state, which the glance status badge shows.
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
