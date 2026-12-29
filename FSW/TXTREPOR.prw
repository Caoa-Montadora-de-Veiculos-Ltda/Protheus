#INCLUDE "TOTVS.CH"
#INCLUDE "REPORT.CH"
/*/{Protheus.doc} TXTREPOR
Programa para possibilitar a impressão de um array
@type function
@version V.12
@author Reinaldo Dias
@since 20/02/2026
/*/
User Function TXTREPOR(aMemo)

	Local oReport

	oReport := ReportDef(aMemo)
	oReport:PrintDialog()

Return

/*/{Protheus.doc} ReportDef
Função para montar o layout do relatório.
@type function
@version V.12
@author Reinaldo Dias
@since 18/02/2026
/*/
Static Function ReportDef(aMemo)

	Local oReport
	Local oSection
	Local aOrdem  := {}
	Local cTitulo := "Impressão do Log de Processamento"
	Local cDescri := "Este relatório tem a finalidade de imprimir o log de processamento."
	Local cReport := "TXTREPOR"

	oReport := TReport():New( cReport, cTitulo, /*cPerg*/, { |oReport| Imprime(oReport,aMemo) }, cDescri )

	oReport:SetLandscape()       // Define a orientacao de pagina do relatorio como paisagem.
	oReport:DisableOrientation() // Desabilita a seleção da orientação (Retrato/Paisagem)
	oReport:HideParamPage()      // Desabilita a impressao da pagina de parametros.
	oReport:SetTotalInLine(.F.)  // Define se os totalizadores serão impressos em linha ou coluna
	oReport:SetLineHeight(30)    // Define a altura da linha.
	oReport:nFontBody := 09      // Define o tamanho da fonte.
	oReport:lBold := .F.

	                      //New(oParent,cTitle                ,uTable,aOrder,lLoadCells,lLoadOrder,uTotalText,lTotalInLine,lHeaderPage,lHeaderBreak,lPageBreak,lLineBreak,nLeftMargin,lLineStyle,nColSpace,lAutoSize,cCharSeparator,nLinesBefore,nCols,nClrBack,nClrFore,nPercentage)
	oSection := TRSection():New(oReport,"Log de Processamento",{ "" },aOrdem)
	oSection:SetLeftMargin(2)

	        //New(oParent,cName    ,cAlias,cTitle,cPicture       ,nSize,lPixel,bBlock,cAlign,lLineBreak,cHeaderAlign,lCellBreak,nColSpace,lAutoSize,nClrBack,nClrFore,lBold)
	TRCell():New(oSection,"MS_LOG" ,""    ,"Log" ,"@!"           ,250  ,      ,      ,      ,.T.)

Return( oReport )

/*/{Protheus.doc} Imprime
Função para impressão do relatório
@type function
@version V.12
@author Reinaldo Dias
@since 18/02/2026
/*/
Static Function Imprime(oReport,aMemo)

	Local oSection := oReport:Section(1)
	Local nAte     := Len(aMemo)
	Local nI

	oReport:SetMeter(nAte)

	For nI := 1 To nAte

		oReport:IncMeter()

		If oReport:Cancel()
			Exit
		EndIf

		oSection:Init()
		oSection:Cell("MS_LOG"):SetBlock({ || aMemo[nI] })
		oSection:PrintLine()

	Next

	oSection:Finish()

Return
