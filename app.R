# ============================================================================
# R SHINY DASHBOARD
# ============================================================================
# 
# Shiny has two main components:
# 1. UI (User Interface) - defines what users see and interact with
# 2. Server - defines the logic and computations behind the scenes
#
# Key Shiny Concepts:
# - Reactive programming: outputs automatically update when inputs change
# - Input widgets: buttons, dropdowns, sliders that users interact with
# - Output elements: plots, tables, text that display results
# - Layout functions: organize the visual structure of your app

# Load required libraries
library(shiny)    # Core Shiny framework for web apps
library(DT)       # Enhanced data tables with sorting/filtering
library(ggplot2)  # Grammar of graphics for creating plots
library(plotly)   # Interactive plots with zoom/hover functionality

# ============================================================================
# USER INTERFACE (UI) - What users see and interact with
# ============================================================================
# The UI defines the visual layout and input controls of your app.
# Think of it as the "front-end" of your web application.

ui <- fluidPage(  # fluidPage creates a responsive layout that adapts to screen size
  # titlePanel creates the main heading at the top of your app
  titlePanel("Data explorer"),
  
  # tabsetPanel creates multiple tabs - users can switch between different views
  # This is useful for organizing different functionalities in your dashboard
  tabsetPanel(
    
    # ========================================================================
    # TAB 1: DATA LOADING AND DISPLAY
    # ========================================================================
    # Each tabPanel creates a new tab with its own content
    tabPanel("Data table",
      
      # sidebarLayout creates a two-column layout: sidebar + main content
      # This is one of the most common Shiny layouts
      sidebarLayout(
        
        # SIDEBAR PANEL - Contains input controls (left side)
        sidebarPanel(
          
          # INPUT WIDGETS - These create interactive controls for users
          # Each input has an ID (first argument) that you reference in server code
          
          # fileInput: allows users to upload files
          fileInput("file", "Choose CSV file",
                   accept = c(".csv")),  # restrict to CSV files only
          
          # checkboxInput: creates a checkbox (TRUE/FALSE)
          checkboxInput("header", "Header", TRUE),  # default is TRUE
          
          # radioButtons: creates radio button groups (single selection)
          radioButtons("sep", "Separator",
                      choices = c(Comma = ",",      # Display name = actual value
                                Semicolon = ";",
                                Tab = "\t"),
                      selected = ","),              # default selection
          
          radioButtons("quote", "Quote",
                      choices = c(None = "",
                                "Double Quote" = '"',
                                "Single Quote" = "'"),
                      selected = '"'),
          
          # tags$hr() creates a horizontal line separator
          tags$hr(),
          
          h4("Data summary"),
          # verbatimTextOutput: displays text output (like console output)
          verbatimTextOutput("summary")  # references output$summary from server
        ),
        
        # MAIN PANEL - Contains output displays (right side)
        mainPanel(
          h3("Data table"),
          # DT::dataTableOutput: creates an interactive data table
          # DT package provides enhanced tables with search, sort, pagination
          DT::dataTableOutput("contents")  # references output$contents from server
        )
      )
    ),
    
    # ========================================================================
    # TAB 2: TIME SERIES VISUALIZATION
    # ========================================================================
    tabPanel("Time series plot",
      sidebarLayout(
        sidebarPanel(
          
          # CONDITIONAL PANELS - Show/hide content based on conditions
          # This panel only appears when data is loaded
          conditionalPanel(
            condition = "output.dataLoaded",  # JavaScript condition
            
            # MORE INPUT WIDGETS for plot customization
            
            # selectInput: creates dropdown menus
            selectInput("dateCol", "Select date column:",
                       choices = NULL),  # choices populated dynamically in server
            
            selectInput("valueCol", "Select value column:",
                       choices = NULL),
            
            # dateRangeInput: creates date picker for range selection
            dateRangeInput("dateRange", "Date range:",
                          start = NULL,  # will be set dynamically
                          end = NULL),
            
            # selectInput with predefined choices for data aggregation
            selectInput("aggregation", "Data aggregation:",
                       choices = list("No aggregation" = "none",
                                    "Hourly average" = "hour",
                                    "Daily average" = "day",
                                    "Weekly average" = "week"),
                       selected = "day"),  # default to daily aggregation
            
            # radioButtons for plot style selection
            radioButtons("plotStyle", "Plot style:",
                        choices = list("Line only" = "line",
                                     "Line + points" = "both"),
                        selected = "line"),
            
            # checkboxInput for optional trend line
            checkboxInput("smooth", "Add trend line", FALSE)
          ),
          
          # This panel shows when no data is loaded
          conditionalPanel(
            condition = "!output.dataLoaded",
            p("Please load a CSV file in the Data table tab first.")
          )
        ),
        
        mainPanel(
          h3("Time series plot"),
          # plotlyOutput: creates interactive plots with zoom, hover, etc.
          plotlyOutput("timeSeriesPlot", height = "500px")
        )
      )
    )
  )
)

# ============================================================================
# SERVER LOGIC - The "back-end" that processes data and creates outputs
# ============================================================================
# The server function contains all the logic that runs behind the scenes.
# It takes three arguments:
# - input: contains all user input values (from UI widgets)
# - output: where you store all outputs to display in UI
# - session: advanced features for managing the user session

server <- function(input, output, session) {
  
  # ========================================================================
  # REACTIVE EXPRESSIONS - The heart of Shiny's reactivity
  # ========================================================================
  # Reactive expressions automatically re-run when their inputs change.
  # Think of them as "smart" functions that only update when needed.
  
  # This reactive expression loads and processes the CSV data
  data <- reactive({
    # req() ensures the input exists before proceeding
    # This prevents errors when the app first loads
    req(input$file)
    
    # Read the uploaded CSV file using user's specified options
    # input$file$datapath contains the temporary file path
    df <- read.csv(input$file$datapath,
                   header = input$header,    # from checkboxInput
                   sep = input$sep,          # from radioButtons
                   quote = input$quote)      # from radioButtons
    
    return(df)
  })
  
  # ========================================================================
  # REACTIVE OUTPUTS - What gets displayed in the UI
  # ========================================================================
  # Output functions create content that appears in your UI.
  # They automatically update when their reactive dependencies change.
  
  # This reactive output checks if data is loaded (for conditional panels)
  output$dataLoaded <- reactive({
    return(!is.null(input$file))
  })
  # outputOptions makes this available to JavaScript (for conditionalPanel)
  outputOptions(output, "dataLoaded", suspendWhenHidden = FALSE)
  
  # RENDER FUNCTIONS create different types of outputs:
  
  # renderDataTable: creates interactive data tables
  output$contents <- DT::renderDataTable({
    data()  # calls our reactive expression to get the data
  }, options = list(scrollX = TRUE))  # enable horizontal scrolling
  
  # renderPrint: displays text output (like console output)
  output$summary <- renderPrint({
    if (!is.null(input$file)) {
      df <- data()  # get the reactive data
      # Display basic information about the dataset
      cat("Rows:", nrow(df), "\n")
      cat("Columns:", ncol(df), "\n")
      cat("Column Names:\n")
      cat(paste(names(df), collapse = ", "))
    }
  })
  
  # ========================================================================
  # OBSERVERS - React to changes and update UI elements
  # ========================================================================
  # observe() blocks run code when reactive inputs change, but don't return values.
  # They're perfect for updating UI elements or performing side effects.
  
  # This observer updates the dropdown choices when new data is loaded
  observe({
    if (!is.null(input$file)) {
      df <- data()
      
      # DYNAMIC UI UPDATES - Modify UI elements based on data
      # updateSelectInput() changes the choices in selectInput widgets
      
      # Detect date columns automatically
      date_cols <- names(df)[sapply(df, function(x) {
        # Try to detect date columns using pattern matching
        if (is.character(x) || is.factor(x)) {
          sample_vals <- head(as.character(x), 10)
          # Common date patterns to look for
          date_patterns <- c("\\d{4}-\\d{2}-\\d{2}", "\\d{2}/\\d{2}/\\d{4}", "\\d{4}/\\d{2}/\\d{2}")
          any(sapply(date_patterns, function(pattern) any(grepl(pattern, sample_vals))))
        } else {
          # Check if column is already a date type
          inherits(x, c("Date", "POSIXct", "POSIXt"))
        }
      })]
      
      # Fallback: if no date columns detected, show all columns
      if (length(date_cols) == 0) {
        date_cols <- names(df)
      }
      
      # Update the date column dropdown
      updateSelectInput(session, "dateCol",
                       choices = date_cols,
                       selected = date_cols[1])
      
      # Find numeric columns for value selection
      numeric_cols <- names(df)[sapply(df, is.numeric)]
      if (length(numeric_cols) == 0) {
        numeric_cols <- names(df)  # fallback to all columns
      }
      
      # Update the value column dropdown
      updateSelectInput(session, "valueCol",
                       choices = numeric_cols,
                       selected = numeric_cols[1])
      
      # Set reasonable date range based on data
      if (length(date_cols) > 0 && !is.null(input$dateCol)) {
        tryCatch({
          date_values <- as.Date(df[[date_cols[1]]])
          if (any(!is.na(date_values))) {
            # Update date range picker with data's actual date range
            updateDateRangeInput(session, "dateRange",
                                start = min(date_values, na.rm = TRUE),
                                end = max(date_values, na.rm = TRUE))
          }
        }, error = function(e) {
          # Gracefully handle date conversion errors
        })
      }
    }
  })
  
  # ========================================================================
  # COMPLEX REACTIVE OUTPUT - Interactive time series plot
  # ========================================================================
  # renderPlotly() creates interactive plots that respond to user inputs
  
  output$timeSeriesPlot <- renderPlotly({
    # req() ensures all required inputs exist before proceeding
    req(input$file, input$dateCol, input$valueCol)
    
    df <- data()  # get the reactive data
    
    # ERROR HANDLING - Wrap complex operations in tryCatch
    tryCatch({
      
      # DATA PREPARATION - Clean and transform data for plotting
      
      # Extract selected columns and standardize names
      plot_data <- df[, c(input$dateCol, input$valueCol)]
      names(plot_data) <- c("date", "value")
      
      # Convert date column to proper datetime format (preserves time information)
      # Try POSIXct first (for datetime), fallback to Date if it fails
      tryCatch({
        plot_data$date <- as.POSIXct(plot_data$date)
      }, error = function(e) {
        plot_data$date <- as.Date(plot_data$date)
      })
      
      # Apply date range filtering if user specified a range
      if (!is.null(input$dateRange)) {
        # Convert date range to same format as plot_data$date for comparison
        start_date <- as.POSIXct(paste(input$dateRange[1], "00:00:00"))
        end_date <- as.POSIXct(paste(input$dateRange[2], "23:59:59"))
        
        plot_data <- plot_data[plot_data$date >= start_date & 
                              plot_data$date <= end_date, ]
      }
      
      # Remove incomplete rows (missing dates or values)
      plot_data <- plot_data[complete.cases(plot_data), ]
      
      # DATA AGGREGATION - Reduce data density for cleaner visualization
      if (input$aggregation != "none" && nrow(plot_data) > 0) {
        # Ensure we have POSIXct for aggregation operations
        if (!inherits(plot_data$date, "POSIXct")) {
          plot_data$date <- as.POSIXct(plot_data$date)
        }
        
        # Create time periods based on aggregation choice
        if (input$aggregation == "hour") {
          plot_data$period <- format(plot_data$date, "%Y-%m-%d %H:00:00")
        } else if (input$aggregation == "day") {
          plot_data$period <- format(plot_data$date, "%Y-%m-%d")
        } else if (input$aggregation == "week") {
          # Calculate week start (Sunday)
          plot_data$period <- format(plot_data$date - as.numeric(format(plot_data$date, "%w")) * 86400, "%Y-%m-%d")
        }
        
        # Aggregate values by averaging within each time period
        plot_data <- aggregate(value ~ period, data = plot_data, FUN = mean, na.rm = TRUE)
        
        # Convert back to appropriate date format based on aggregation
        if (input$aggregation == "hour") {
          plot_data$date <- as.POSIXct(plot_data$period)
        } else {
          plot_data$date <- as.Date(plot_data$period)
        }
        plot_data$period <- NULL
      }
      # If no aggregation, plot_data$date keeps its original format (POSIXct or Date)
      
      # Handle empty data case
      if (nrow(plot_data) == 0) {
        p <- ggplot() + 
          annotate("text", x = 0.5, y = 0.5, label = "No data to display") +
          theme_void()
      } else {
        
        # PLOT CREATION using ggplot2
        
        # Sort data chronologically for proper line connections
        plot_data <- plot_data[order(plot_data$date), ]
        
        # Create dynamic plot title based on aggregation
        plot_title <- if (input$aggregation == "none") {
          paste("Time series:", input$valueCol)
        } else {
          agg_labels <- list("hour" = "Hourly", "day" = "Daily", "week" = "Weekly")
          paste("Time series:", input$valueCol, "-", agg_labels[[input$aggregation]], "average")
        }
        
        # Determine appropriate x-axis label based on data type and aggregation
        x_label <- if (input$aggregation == "none" && inherits(plot_data$date, "POSIXct")) {
          "Date and Time"
        } else {
          "Date"
        }
        
        # Build the base ggplot with clean styling
        p <- ggplot(plot_data, aes(x = date, y = value)) +
          geom_line(color = "#2E86AB", linewidth = 1, alpha = 0.8) +  # main time series line
          labs(title = plot_title,
               x = x_label,
               y = input$valueCol) +
          theme_minimal() +  # clean, modern theme
          theme(
            plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
            axis.title = element_text(size = 12),
            axis.text = element_text(size = 10),
            panel.grid.minor = element_blank(),  # remove minor grid lines
            panel.grid.major = element_line(color = "grey90", linewidth = 0.5)
          )
        
        # CONDITIONAL PLOT ELEMENTS - Add based on user preferences
        
        # Add points if user selected "Line + points" style
        if (input$plotStyle == "both") {
          p <- p + geom_point(color = "#2E86AB", size = 2, alpha = 0.7)
        }
        
        # Add trend line if user checked the option
        if (input$smooth) {
          p <- p + geom_smooth(method = "loess", se = TRUE, color = "red", alpha = 0.3)
        }
      }
      
      # CONVERT TO INTERACTIVE PLOT
      # ggplotly() converts static ggplot to interactive plotly chart
      # This adds zoom, pan, hover tooltips, and other interactive features
      ggplotly(p)
      
    }, error = function(e) {
      # ERROR HANDLING - Display user-friendly error message
      # If any part of the plotting fails, show an informative message
      p <- ggplot() + 
        annotate("text", x = 0.5, y = 0.5, 
                label = paste("Error creating plot:", e$message)) +
        theme_void()
      ggplotly(p)
    })
  })
}

# ============================================================================
# RUN THE APPLICATION
# ============================================================================
# shinyApp() combines the UI and server into a complete web application
# This is the final step that launches your dashboard

shinyApp(ui = ui, server = server)

# ============================================================================
# HOW TO EXTEND THIS DASHBOARD
# ============================================================================
# 
# To add new features to your Shiny dashboard:
# 
# 1. ADD NEW INPUT WIDGETS to the UI:
#    - Use functions like selectInput(), sliderInput(), textInput(), etc.
#    - Give each widget a unique ID (first argument)
# 
# 2. CREATE REACTIVE EXPRESSIONS for data processing:
#    - Use reactive() for computations that multiple outputs depend on
#    - Use observe() for side effects (updating UI, etc.)
# 
# 3. ADD NEW OUTPUTS to display results:
#    - Use render functions: renderPlot(), renderTable(), renderText(), etc.
#    - Reference them in UI with corresponding output functions
# 
# 4. COMMON PATTERNS:
#    - File uploads: fileInput() + read.csv()
#    - Dynamic UI: updateSelectInput(), conditionalPanel()
#    - Interactive plots: ggplot2 + plotly
#    - Data tables: DT package for enhanced tables
# 
# 5. DEBUGGING TIPS:
#    - Use browser() to set breakpoints in server code
#    - Check the R console for error messages
#    - Use reactiveValues() for complex state management
#    - Test individual reactive expressions in isolation
# 
# Remember: Shiny's reactive programming means outputs automatically update
# when their input dependencies change. This creates responsive, interactive
# dashboards with minimal code!
