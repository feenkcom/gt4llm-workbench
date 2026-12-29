"
I am the guard of Refresh image and Update image: on fresh state (read when I run, not the monitor's latest probe), I refuse before anything is removed.

I refuse unless the installation is the session's own image folder, no image runs from it, no other work session links into it, the agent folder is not inside it, the image source can provide a new one, and no repository that the refresh does not keep has work that exists nowhere else ({{gtMethod:GtLImageRefresh>>#checkGuardsIn:}}). I change nothing. My host intent is #refreshImage, so a host that cannot replace an image refuses the plan when it is made. {{gtClass:GtLRefreshImagePlanner}} adds me.
"
Class {
	#name : 'GtLCheckRefreshableAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLCheckRefreshableAction class >> hostIntent [
	"Refresh provisions a copy of an installation beside the old one and swaps it in."

	^ #refreshImage
]

{ #category : 'declaring' }
GtLCheckRefreshableAction class >> jsonType [
	^ 'session.checkRefreshable'
]

{ #category : 'accessing' }
GtLCheckRefreshableAction >> intent [
	^ 'refuses unless the image is the session''s own and stopped, nothing links into it, its source can provide a new one and no repository with unsaved work would be lost; nothing is changed yet'
]

{ #category : 'accessing' }
GtLCheckRefreshableAction >> label [
	^ 'Check the image can be replaced'
]

{ #category : 'running' }
GtLCheckRefreshableAction >> performIn: aContext [
	(GtLImageRefresh workSession: (self workSessionIn: aContext) step: aContext)
		checkGuardsIn: aContext
]
