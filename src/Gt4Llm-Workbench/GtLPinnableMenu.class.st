"
I make a work session's Lifecycle and Actions menus and the New session form pinnable like GT's context menus: a handle at the top middle detaches them into the space. A pinned menu shows the items as they were when it opened; an item still checks its gate when clicked, and an item that shows its plan first opens that plan, with Run, in the next pane.
"
Class {
	#name : 'GtLPinnableMenu',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'building' }
GtLPinnableMenu class >> decorate: aMenuItems for: aWorkSession [
	^ BrMenuDecoratoringModel new
		menuModel: aMenuItems;
		decorator: [ :aMenuElement | 
			self
				makePinnable: aMenuElement
				menu: aMenuItems
				whenPinned: [ self openPlansOfPlanFirstItemsIn: aMenuItems of: aWorkSession ] ]
]

{ #category : 'building' }
GtLPinnableMenu class >> makePinnable: anElement menu: aMenuModel whenPinned: aBlock [
	"The handle sits at the top middle; dragging it detaches the element into the space and closes the dropdown. Spawns from the pinned element go to the dropdown's button (withAllPinActions), so they open next to the tool."

	anElement
		background: anElement theme default contentBackground;
		addAptitude: (BrGlamorousPopoverPinnableAptitude new
				withAllPinActions;
				menuModel: aMenuModel;
				withPostEndPinBlock: [ :aContext | aBlock cull: aContext ]).
	^ anElement
]

{ #category : 'private' }
GtLPinnableMenu class >> openPlansOfPlanFirstItemsIn: aMenuItems of: aWorkSession [
	"A pinned menu has no submenus, so an item whose submenu showed its plan opens that plan, built at the click, with Run in the next pane."

	| thePlanFirstActions |
	thePlanFirstActions := Dictionary new.
	aWorkSession actions
		do: [ :each | 
			(each isAllowed and: [ each menuBehaviour = #showsItsPlan ])
				ifTrue: [ thePlanFirstActions at: each menuItemId put: each ] ].
	aMenuItems items
		do: [ :eachItem | 
			thePlanFirstActions
				at: eachItem id
				ifPresent: [ :anAction | 
					eachItem
						hideOnClick: false;
						action: [ :anElement | anElement phlow spawnObject: anAction plan ] ] ]
]
