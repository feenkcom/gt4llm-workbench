"
I make a work session's Lifecycle and Actions menus, and the New session form, pinnable like GT's context menus.

Dragging the handle at the top middle detaches them into the space. {{gtMethod:GtLPinnableMenu class>>#decorate:for:}} decorates a work session's menu; {{gtMethod:GtLPinnableMenu class>>#makePinnable:menu:whenPinned:}} makes any dropdown content pinnable (the New session form of {{gtClass:GtLWorkSessionRequestElement}}). A pinned menu shows the items as they were when it opened, but an item still checks whether it is allowed when clicked. A pinned menu has no submenus, so an item that shows its plan first opens its current plan with Run in the next pane ({{gtMethod:GtLWorkSessionMenuItem>>#clickInPinnedMenuFrom:}}): after a Run, or after another operation changed the work session, a click opens a new plan, never the one that ran or a stale one.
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
	| thePlanFirstActions |
	thePlanFirstActions := Dictionary new.
	aWorkSession menuItems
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
						action: [ :anElement | anAction clickInPinnedMenuFrom: anElement ] ] ]
]
