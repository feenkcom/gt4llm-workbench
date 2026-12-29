"
I show the status badge of a work session ({{gtClass:GtLStatusBadge}}) as a small rounded badge in its reserved colour.

The header of a work session, the rows of the Sessions list and of the Start card, the workbench's Table view and {{gtMethod:GtLStatusBadge class>>#gtStatusesFor:}} use me, so a status looks the same everywhere. I show only the status's label; the reason is shown next to me by the element that uses me. Set what I show with {{gtMethod:GtLStatusBadgeElement>>#status:}}.
"
Class {
	#name : 'GtLStatusBadgeElement',
	#superclass : 'BrHorizontalPane',
	#instVars : [
		'status',
		'marker',
		'label'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLStatusBadgeElement >> badgeColor [
	^ marker background paint color
]

{ #category : 'initialization' }
GtLStatusBadgeElement >> initialize [
	super initialize.
	label := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new glamorousRegularFont fontSize: 11);
			text: ''.
	marker := BrFrame new
			fitContent;
			geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
			padding: (BlInsets
					top: 1
					left: 6
					bottom: 1
					right: 6);
			addChild: label;
			yourself.
	self
		fitContent;
		alignCenterLeft;
		addChild: marker
]

{ #category : 'accessing' }
GtLStatusBadgeElement >> labelText [
	^ label text asString
]

{ #category : 'accessing' }
GtLStatusBadgeElement >> status [
	^ status
]

{ #category : 'accessing' }
GtLStatusBadgeElement >> status: aStatusBadge [
	status := aStatusBadge.
	marker background: aStatusBadge color.
	label
		text: (aStatusBadge label asRopedText foreground: aStatusBadge textColor)
]
