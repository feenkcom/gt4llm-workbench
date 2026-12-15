"
I show a glance status as a small rounded badge in its reserved colour, as the ACP session's state badge does. The header, the rows of the Sessions list and the Table use me; the reason is shown next to me, not in me.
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
