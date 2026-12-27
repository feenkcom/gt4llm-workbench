"
I show the glance status of a work session ({{gtClass:GtLGlanceStatus}}) as a small rounded badge in its reserved colour.

The header of a work session, the rows of the Sessions list and of the Start card, the workbench's Table view and {{gtMethod:GtLGlanceStatus class>>#gtStatusesFor:}} use me, so a status looks the same everywhere. I show only the status's label; the reason is shown next to me by the element that uses me. Set what I show with {{gtMethod:GtLGlanceStatusBadgeElement>>#status:}}.
"
Class {
	#name : 'GtLGlanceStatusBadgeElement',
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
GtLGlanceStatusBadgeElement >> badgeColor [
	^ marker background paint color
]

{ #category : 'initialization' }
GtLGlanceStatusBadgeElement >> initialize [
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
GtLGlanceStatusBadgeElement >> labelText [
	^ label text asString
]

{ #category : 'accessing' }
GtLGlanceStatusBadgeElement >> status [
	^ status
]

{ #category : 'accessing' }
GtLGlanceStatusBadgeElement >> status: aGlanceStatus [
	status := aGlanceStatus.
	marker background: aGlanceStatus color.
	label
		text: (aGlanceStatus label asRopedText foreground: aGlanceStatus textColor)
]
