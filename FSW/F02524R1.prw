//Bibliotecas
#Include "Totvs.ch"
#Include "TopConn.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
 
//Alinhamentos
#Define PAD_LEFT    0
#Define PAD_RIGHT   1
#Define PAD_CENTER  2
#Define PAD_JUSTIFY 3 
 
//Cor(es)
Static nCorCinza := RGB(110, 110, 110)
Static nCorLinha := RGB(165, 255, 203)
 
/*/{Protheus.doc} F02524R1

Relatorio espelho para conferencia de apuração EFD PIS/COF

@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/
User Function F02524R1()

    Local aArea    := FWGetArea()
    Local aPergs   := {}
    Local dDataDe  := sToD("")//:= FirstDate(Date())
         
    aAdd(aPergs, {1, "Periodo de apuração",  dDataDe,  "", ".T.", "", ".T.", 80,  .F.})
         
    If ParamBox(aPergs, 'Informe os parâmetros', /*aRet*/, /*bOk*/, /*aButtons*/, /*lCentered*/, /*nPosx*/, /*nPosy*/, /*oDlgWizard*/, /*cLoad*/, .F., .F.)

        Processa({|| fProcessa()})

    EndIf
     
    FWRestArea(aArea)

Return Nil
 
/*/{Protheus.doc} fProcessa

Processa o relatorio de apuração EFD
@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/ 
Static Function fProcessa()

    Local aArea        := FWGetArea()
    Local a            := 0
    Local aDados       := {}
    Local aAbaApur     := {'ABA1','ABA2','ABA3','ABA4','ABA5','ABA5A','ABA6','ABA7'}
    Local cArquivo     := 'F02524R1'+RetCodUsr()+'_' + dToS(Date()) + '_' + StrTran(Time(), ':', '-') + '.pdf'

    Private cReg        := ""
	Private cDescReg    := ""
    Private oPrintPvt
    Private oBrushLin  := TBrush():New(,nCorLinha)
    Private cHoraEx    := Time()
    Private nPagAtu    := 1
    Private cLogoEmp   := fLogoEmp()

    Private nLinAtu    := 0
	Private nLinBox    := 0
    Private nLinFin    := 800
    Private nColIni    := 010
    Private nColFin    := 850
	Private nBoxUp     := 0
    Private nColMeio   := (nColFin-nColIni)/2
    Private nAlturLin  := 15
    Private nColAtual  := 0
    Private nColLargu  := ((nColFin - nColIni) / 3) - 10

    Private cNomeFont  := 'Arial'
	Private oFontTit   := TFont():New(cNomeFont, /*uPar2*/, -20, /*uPar4*/, .T., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
    Private oFontSubT  := TFont():New(cNomeFont, /*uPar2*/, -15, /*uPar4*/, .F., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
    Private oFontCabN  := TFont():New(cNomeFont, /*uPar2*/, -12, /*uPar4*/, .T., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
	Private oFontDado  := TFont():New(cNomeFont, /*uPar2*/, -12, /*uPar4*/, .F., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
    Private oFontRod   := TFont():New(cNomeFont, /*uPar2*/, -8,  /*uPar4*/, .F., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
    Private oFontMin   := TFont():New(cNomeFont, /*uPar2*/, -7,  /*uPar4*/, .F., /*uPar6*/, /*uPar7*/, /*uPar8*/, /*uPar9*/, .F.)
        
    STATIC NAOCUMULAT	:= '1'
	STATIC CUMULAT 		:= '2'
    STATIC PIS 			:= '1'	
	STATIC COF 			:= '2'
    STATIC LCARREGA		:= .T.
  
    //Criando o objeto de impressao
    oPrintPvt := FWMSPrinter():New(;
            cArquivo,;    // cFilePrinter
            IMP_PDF,;     // nDevice
            .F.,;         // lAdjustToLegacy
            ,;            // cPathInServer
            .F.,;         // lDisabeSetup
            ,;            // lTReport
            @oPrintPvt,;  // oPrintSetup
            ,;            // cPrinter
            ,;            // lServer
            ,;            // lParam10
            ,;            // lRaw
            .T.;          // lViewPDF
    )
    oPrintPvt:cPathPDF := GetTempPath()
    oPrintPvt:SetResolution(72)
    oPrintPvt:GetOrientation()           //1-Retrato 2-Paisagem
    oPrintPvt:SetPaperSize(DMPAPER_A4)
    oPrintPvt:SetMargin(0, 0, 0, 0)

	fRegime(Substr(DTOS(MV_PAR01),1,6),@cReg,@cDescReg)
	nTpimp := oPrintPvt:GetOrientation()

    /* Percorre todos os resultados das apuraçoes */

	IF !Empty(cReg)

		For a := 1 To Len(aAbaApur)
			
			IF aAbaApur[a] == 'ABA1'

				aDados := fGetApur('ABA1') //Resumo das operações de saidas

				fImpCab('ABA1',aDados,nTpimp)
				fImpDados('ABA1',aDados,nTpimp)

			ElseIf aAbaApur[a] == 'ABA2'

				aDados := fGetApur('ABA2') //Resumo das operações de entradas

				fImpCab('ABA2',aDados,nTpimp)
				fImpDados('ABA2',aDados,nTpimp)
		
			ElseIf aAbaApur[a] == 'ABA3'

				aDados := fGetApur('ABA3') 

				fImpCab('ABA3',aDados,nTpimp)
				fImpDados('ABA3',aDados,nTpimp)//Composição dos débitos
			
			ElseIf aAbaApur[a] == 'ABA4'

				aDados := fGetApur('ABA4') 

				fImpCab('ABA4',aDados,nTpimp)
				fImpDados('ABA4',aDados,nTpimp)//Composição dos créditos
			
			ElseIf aAbaApur[a] == 'ABA5'

				aDados := fGetApur('ABA5') 

				fImpCab('ABA5',aDados,nTpimp)
				fImpDados('ABA5',aDados,nTpimp)//Apuração
			
			ElseIf aAbaApur[a] == 'ABA5A'

				aDados := fGetApur('ABA5A') 

				fImpCab('ABA5A',aDados,nTpimp)
				fImpDados('ABA5A',aDados,nTpimp)//Apuração parte inferior
			
			ElseIf aAbaApur[a] == 'ABA6'

				aDados := fGetApur('ABA6') 

				fImpCab('ABA6',aDados,nTpimp)
				fImpDados('ABA6',aDados,nTpimp) //PIS - Folha de salário
			
			ElseIf aAbaApur[a] == 'ABA7'

				aDados := fGetApur('ABA7') 

				fImpCab('ABA7',aDados,nTpimp)
				fImpDados('ABA7',aDados,nTpimp) //Apuração - CPRB
			EndIF
		
		Next
          
    	oPrintPvt:Preview()
	EndIF
  
    FWRestArea(aArea)

Return
 
/*/{Protheus.doc} fLogoEmp
Retorna o caminho do logo da empresa
@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/
Static Function fLogoEmp()

    Local cLogo       := '\system\_lgmid.bmp'

Return cLogo
 
/*/{Protheus.doc} fImpCab
Imprime cabecalho do relatorio
@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/
Static Function fImpCab(cTabela,aDados,nTpimp)

    Local cTexto   := ''
	Local b
    Local nLinCab 
    
	For b := 1 to Len(aDados)
	

		IF cTabela == "ABA1"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015
    
			If File(cLogoEmp)
				oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - OPERAÇÕES DE SAÍDA' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Operações de Saida por SCT e Regime' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 240 
				nLargcol := 145
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 085
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição' , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

				IF nTpimp == 1

					oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 1, nColIni + 3        ,  'Base de calculo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
					oPrintPvt:SayAlign(nLinAtu + 11, nColIni + 3        ,  'Não cumulativo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 1, nColIni + 3        ,  'Receita'       , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
					oPrintPvt:SayAlign(nLinAtu + 11, nColIni + 3        ,  'Não cumulativo'       , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol), "-4")
					oPrintPvt:SayAlign(nLinAtu + 1, nColIni + 3        ,  'Base de calculo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
					oPrintPvt:SayAlign(nLinAtu + 11, nColIni + 3        ,  'Cumulativo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 1, nColIni + 3        ,  'Receita'           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
					oPrintPvt:SayAlign(nLinAtu + 11, nColIni + 3       ,  'Cumulativo'           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

				Else
					oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Base de calc - Não cumulativo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Receita - Não cumulativo'       , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol), "-4")
					oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Base de calculo - cumulativo'   , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

					oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
					oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Receita - cumulativo'           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
				Endif
			Exit
		Endif

		IF cTabela == "ABA2"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - OPERAÇÕES DE ENTRADA' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Operações de Entrada por SCT e Regime' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                                                , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Base de calculo'                         , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 
			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valor da Operação'       , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			Exit

		EndIf

		IF cTabela == "ABA3"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - COMPOSIÇÃO DOS DEBITOS' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Resumo da Composição dos Débitos'
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores de PIS'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 
			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores da COFINS'  , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			Exit

		Endif

		IF cTabela == "ABA4"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - COMPOSIÇÃO DOS CREDITOS' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Resumo da Composição dos Créditos'
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Creditos de PIS'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 
			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Creditos da COFINS'  , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			Exit

		Endif

		IF cTabela == "ABA5"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - APURAÇÃO' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Apuração de PIS COFINS'
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores de PIS'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 
			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , 100, nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores da COFINS'  , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			Exit

		Endif

		IF cTabela == "ABA5A"
			
			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 146
				nColFin  := 0

				nLinAtu := nBoxUp + 20

			ElseIf nTpimp == 1//retrato

				nColIni  := 300 
				nLargcol := 93
				nColFin  := 0

				oPrintPvt:StartPage() 
				nBoxUp := 20

			EndIF

			cTexto := 'Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Informações Sobre o Recolhimento dos Tributos'
			oPrintPvt:SayAlign(nLinAtu, 010, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinAtu += 25

			oPrintPvt:Box( nLinAtu        , 10, nLinAtu+27 , nColIni, "-4") 
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , nLinAtu+27 , nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Código da Receita'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 
			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , nLinAtu+27 , nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valor Trib. a pagar'  , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni := nColFin , nLinAtu+27 , nColFin  := (nColIni + nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Data de vencimento'  , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
			
			Exit

		Endif

		IF cTabela == "ABA6"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - PIS - FOLHA SALÁRIO' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Valor de PIS Sobre Folha de Salário'
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 410 
				nLargcol := 410
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 340
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                           , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores de PIS'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 	
			Exit

		Endif

		IF cTabela == "ABA7"

			oPrintPvt:StartPage()

			nColIni  := 010
			nLinCab  := 015

			If File(cLogoEmp)
					oPrintPvt:SayBitmap(015, nColIni, cLogoEmp, 080, 040)
			EndIf
			
			cTexto := ' | APURAÇÃO DE IMPOSTOS EFD - CPRB' 
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontTit, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)

			nLinCab += 025

			cTexto := ' | Período: '+MesExtenso(MV_PAR01)+'/'+cValToChar(Year(MV_PAR01))+' - Regime '+Alltrim(cDescReg)+' - Contrib. Prev. Sobre a Receita Bruta
			oPrintPvt:SayAlign(nLinCab, 090, cTexto, oFontSubT, 900, 20, /*nClrText*/, 0/*PAD_LEFT*, /*nAlignVert*/)
			
			nLinCab += 023
			oPrintPvt:Line(nLinCab,   nColIni, nLinCab,   850)

			//Atualizando a linha inicial do relatorio
			nLinAtu := nLinCab + 13

			IF nTpimp == 2 //paisagem

				nColIni  := 410 
				nLargcol := 410
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 340
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nLinAtu        , 10, 100, nColIni, "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, 15,  'Descrição'                    , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nLinAtu        , nColIni            , 100, nColFin  := (nColIni+nLargcol) , "-4")
			oPrintPvt:SayAlign(nLinAtu + 7, nColIni + 3        ,  'Valores'     , oFontCabN,   200, 10, ,    PAD_LEFT, /*nAlignVert*/)
 	
			Exit

		Endif
	Next
      
Return

/*/{Protheus.doc} fImpDados
Imprime os dados do relatorio de conferencia EFD
@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/
Static Function fImpDados(cTabela,aDados,nTpimp)

	Local c
	
	IF Alltrim(cTabela) == "ABA5A"
		nBoxUp := (nLinAtu + 27)
	else
		nBoxUp := 100
	EndIF

	For c := 1 to Len(aDados)

		IF cTabela == "ABA1"

			IF nTpimp == 2 //paisagem

				nColIni  := 240 
				nLargcol := 145
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 085
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][4],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         ,  nColIni := nColFin , nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][5],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA2"

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA3"

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni    , nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA4"

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA5"

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 220
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 380 
				nLargcol := 100
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF
		
		IF cTabela == "ABA5A"

			IF nTpimp == 2 //paisagem

				nColIni  := 380 
				nLargcol := 146
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 300 
				nLargcol := 93
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][3],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni := nColFin, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(aDados[c][2][3])                                 , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA6"

			IF nTpimp == 2 //paisagem

				nColIni  := 410 
				nLargcol := 410
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 340
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

		IF cTabela == "ABA7"

			IF nTpimp == 2 //paisagem

				nColIni  := 410 
				nLargcol := 410
				nColFin  := 0

			ElseIf nTpimp == 1//retrato

				nColIni  := 240 
				nLargcol := 340
				nColFin  := 0

			EndIF

			oPrintPvt:Box( nBoxUp        , 10, nBoxUp + 27 , nColIni, "-4")
			oPrintPvt:SayAlign(nBoxUp + 7, 15,  Alltrim(aDados[c][2][1])   , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			oPrintPvt:Box( nBoxUp         , nColIni, nBoxUp + 27, nColFin  := (nColIni+nLargcol), "-4")
			oPrintPvt:SayAlign(nBoxUp + 7 , nColIni + 7,  Alltrim(Transform(aDados[c][2][2],"@E 999,999,999.99"))  , oFontDado,   500, 10, ,    PAD_LEFT, /*nAlignVert*/)

			nBoxUp   += 27

			fQuebra(nTpimp)

		EndIF

	Next

Return Nil

/*/{Protheus.doc} fQuebra
Qubra a pagina se chegar ao final
@author Gilvan Reis
@since 16/01/2026
@version 1.0
/*/
Static Function fQuebra(nTpimp)
    
	If nTpimp == 2 //paisagem
				
		If nBoxUp > 560
					
			oPrintPvt:StartPage() 

			nBoxUp := 50
		EndIF
	Endif

	If nTpimp == 1 //Retrato

		If nBoxUp > 800
					
			oPrintPvt:StartPage() 

			nBoxUp := 50
		EndIF
	Endif

Return

/*/{Protheus.doc} fRegime

Retorna o regime de apuração do periodo selecionado

@author Gilvan Reis
@since 15/01/2026
*/
Static Function fRegime(dDtPeri,cReg,cDescReg)

Local cAliasCkr := GetNextAlias()

    BeginSQL alias cAliasCkr

        SELECT CKR.CKR_REGIME 

        FROM  %Table:CKR% CKR         
        WHERE CKR.%NotDel%
        AND   SUBSTR(CKR.CKR_PER,1,6) = %Exp:dDtPeri%

        FETCH FIRST 1 ROWS ONLY 
    
    EndSQL

    (cAliasCkr)->(DbGoTop())

	IF (cAliasCkr)->(!EOF())

        cReg := cValToChar((cAliasCkr)->CKR_REGIME)

		Do Case
			Case Alltrim(cReg) == "1" 
				cDescReg := "Não Cumulativo"
			Case Alltrim(cReg) == "2" 
				cDescReg := "Cumulativo"
			Case Alltrim(cReg) == "3" 
				cDescReg := "Caixa"
			Case Alltrim(cReg) == "4" 
				cDescReg := "Cumulativo e Não Cumulativo"
			Otherwise
				cDescReg := ""
		EndCase
    else
        FWAlertInfo("Não foi possivel localizar ou determinar o regime de apuração, verifique o periodo digitado !", "REGIME DE APURAÇÃO")
    Endif

    (cAliasCkr)->(DbCloseArea())

Return (cReg,cDescReg)

/*/{Protheus.doc} fGetApur

Retorna os dados de apuracao PIS/COFINS EFD

@author Gilvan Reis
@since 15/01/2026
*/
Static Function fGetApur(cTabela)

Local aLoad  	:= {}
Local aGuias	:= {}
Local nCont		:= 0
Local nX		:= 0
Local cCstTrib	:= '01/02/03'
Local cCstNTrib	:= '04/05/06/07/08/09/49'
Local cSeqTrib	:= '4'
Local lNewProc	:= .F.
Local oSaiCST
Local oEntCST
Local oDebito
Local oCredito
Local oApurPIS
Local oApurCof
Local oGuias
Local oPisFolha
Local oCPRB
Local lF2Z	    := AliasIndic("F2Z")
Local lProcCPRB	:= .F.
Local i			:= 0
Local aDados	:= {}
Local cConsol   := "2"

Do Case
	Case cTabela == 'ABA1'		
		
		//Cria Objeto de saídas por CST
		oSaiCST 	:= VALORESCST():New()	
		oSaiCST:SetConsol(cConsol) 
		
		//Passa período de referência
		oSaiCST:SetDtIni(MV_PAR01) 
		
		//Carrega valores de saídas por CST
		oSaiCST:LoadTotCST()	
		//---------------------------------------------------------------------------------
		// Insere informações na primeira tela da apuração - Resumo das operações de saídas
		//---------------------------------------------------------------------------------
		aAdd( aLoad, { nX++,  { '',,,,} } )
		aAdd( aLoad, { nX++,  { "01 - Tributável Alíquota Básica"                     , oSaiCST:GetBaseNC('01'),oSaiCST:GetRecNC('01'), oSaiCST:GetBaseC('01'), oSaiCST:GetRecC('01')} } )//'01 - Tributável Alíquota Básica'		
		aAdd( aLoad, { nX++,  { "02 - Tributável Alíquota Diferenciada"               , oSaiCST:GetBaseNC('02'),oSaiCST:GetRecNC('02'), oSaiCST:GetBaseC('02'), oSaiCST:GetRecC('02')} } )//'02 - Tributável Alíquota Diferenciada'		
		aAdd( aLoad, { nX++,  { "03 - Tributável Alíquota em Reais"                   , 0				       ,oSaiCST:GetRecNC('03'), 0						 , oSaiCST:GetRecC('03')} } )//'03 - Tributável Alíquota em Reais'		
		aAdd( aLoad, { nX++,  { "04 - Tributável Monofásica - Revenda a Alíquota Zero", oSaiCST:GetBaseNC('04'),oSaiCST:GetRecNC('04'), oSaiCST:GetBaseC('04'), oSaiCST:GetRecC('04')} } )//'04 - Tributável Monofásica - Revenda a Alíquota Zero'		
		aAdd( aLoad, { nX++,  { "05 - Tributável Substituição Tributária"             , oSaiCST:GetBaseNC('05'),oSaiCST:GetRecNC('05'), oSaiCST:GetBaseC('05'), oSaiCST:GetRecC('05')} } )//'05 - Tributável Substituição Tributária'		
		aAdd( aLoad, { nX++,  { "06 - Tributável a Alíquota Zero"                     , oSaiCST:GetBaseNC('06'),oSaiCST:GetRecNC('06'), oSaiCST:GetBaseC('06'), oSaiCST:GetRecC('06')} } )//'06 - Tributável a Alíquota Zero'		
		aAdd( aLoad, { nX++,  { "07 - Isenta da Contribuição"                         , oSaiCST:GetBaseNC('07'),oSaiCST:GetRecNC('07'), oSaiCST:GetBaseC('07'), oSaiCST:GetRecC('07')} } )//'07 - Isenta da Contribuição'		
		aAdd( aLoad, { nX++,  { "08 - Sem Incidência da Contribuição"                 , oSaiCST:GetBaseNC('08'),oSaiCST:GetRecNC('08'), oSaiCST:GetBaseC('08'), oSaiCST:GetRecC('08')} } )//'08 - Sem Incidência da Contribuição'		
		aAdd( aLoad, { nX++,  { "09 - Suspensão da Contribuição"                      , oSaiCST:GetBaseNC('09'),oSaiCST:GetRecNC('09'), oSaiCST:GetBaseC('09'), oSaiCST:GetRecC('09')} } )//'09 - Suspensão da Contribuição'		
		aAdd( aLoad, { nX++,  { "49 - Outras Operações"                               , oSaiCST:GetBaseNC('49'),oSaiCST:GetRecNC('49'), oSaiCST:GetBaseC('49'), oSaiCST:GetRecC('49')} } )//'49 - Outras Operações'
		aAdd( aLoad, { nX++,  { '',,,,} } )
		aAdd( aLoad, { nX++,  { "Valor Total da Operações tributadas"                 , oSaiCST:GetBaseNC('01/02')	,oSaiCST:GetRecNC(cCstTrib)		, oSaiCST:GetBaseC('01/02')		, oSaiCST:GetRecC(cCstTrib)} } )//'Valor Total da Operações tributadas'
		aAdd( aLoad, { nX++,  { "Valor Total da Operações não tributadas"             , oSaiCST:GetBaseNC(cCstNTrib)	,oSaiCST:GetRecNC(cCstNTrib)	, oSaiCST:GetBaseC(cCstNTrib)	, oSaiCST:GetRecC(cCstNTrib)} } )//'Valor Total da Operações não tributadas'
		aAdd( aLoad, { nX++,  { '',,,,} } )
		oSaiCST	:= nil

    Case cTabela == 'ABA2'		
		//---------------------------------------------------------------------------------
		// Insere informações na segunda tela da apuração - Resumo das operações de entrada
		//---------------------------------------------------------------------------------
		
		//Cria Objeto de entradas por CST
		oEntCST 	:= VALORESCST():New()	
		oEntCST:SetConsol(cConsol)
		
		//Passa período de referência		
		oEntCST:SetDtIni(MV_PAR01)  
		
		//Carrega valores de entradas por CST
		oEntCST:LoadTotCST()	

		aAdd( aLoad, {nX++,  { '',,} } )
		aAdd( aLoad, {nX++,  { Space(35)+"-- operações com direito ao crédito --",,} } ) //'-- operações com direito ao crédito --'
		aAdd( aLoad, {nX++,  { ''      ,    ,    ,     ,     } } )
		aAdd( aLoad, {nX++,  { "50 - Vinculada a Receita Tributada"                                             , oEntCST:GetBaseNC('50'), oEntCST:GetRecNC('50')} } )//'50 - Vinculada a Receita Tributada'
		aAdd( aLoad, {nX++,  { "51 - Vinculada a Receita Não Tributada"                                         , oEntCST:GetBaseNC('51'), oEntCST:GetRecNC('51')} } )//'51 - Vinculada a Receita Não Tributada'
		aAdd( aLoad, {nX++,  { "52 - Vinculada a Receita de Exportação"                                         , oEntCST:GetBaseNC('52'), oEntCST:GetRecNC('52')} } )//'52 - Vinculada a Receita de Exportação'
		aAdd( aLoad, {nX++,  { "53 - Vinculada a Receita Tributada e Não Tributada"                             , oEntCST:GetBaseNC('53'), oEntCST:GetRecNC('53')} } )//'53 - Vinculada a Receita Tributada e Não Tributada'
		aAdd( aLoad, {nX++,  { "54 - Vinculada a Receita Tributada e Exportação"                                , oEntCST:GetBaseNC('54'), oEntCST:GetRecNC('54')} } )//'54 - Vinculada a Receita Tributada e Exportação'
		aAdd( aLoad, {nX++,  { "55 - Vinculada a Receita Não Tributada e Exportação"                            , oEntCST:GetBaseNC('55'), oEntCST:GetRecNC('55')} } )//'55 - Vinculada a Receita Não Tributada e Exportação'
		aAdd( aLoad, {nX++,  { "56 - Vinculada a Receita Tributada, Não tributada e Exportação"                 , oEntCST:GetBaseNC('56'), oEntCST:GetRecNC('56')} } )//'56 - Vinculada a Receita Tributada, Não tributada e Exportação'
		aAdd( aLoad, {nX++,  { '',,} } )
		aAdd( aLoad, {nX++,  { Space(35)+"-- operações com direito ao crédito presumido",,} } )//'-- operações com direito ao crédito presumido'
		aAdd( aLoad, {nX++,  { '',,} } )
		aAdd( aLoad, {nX++,  { "60 - Crédito Presumido Vinculada a Receita Tributada"                            , oEntCST:GetBaseNC('60'), oEntCST:GetRecNC('60')} } )//'60 - Crédito Presumido Vinculada a Receita Tributada'
		aAdd( aLoad, {nX++,  { "61 - Crédito Presumido Vinculada a Receita Não Tributada"                        , oEntCST:GetBaseNC('61'), oEntCST:GetRecNC('61')} } )//'61 - Crédito Presumido Vinculada a Receita Não Tributada'
		aAdd( aLoad, {nX++,  { "62 - Crédito Presumido Vinculada a Receita de Exportação"                        , oEntCST:GetBaseNC('62'), oEntCST:GetRecNC('62')} } )//'62 - Crédito Presumido Vinculada a Receita de Exportação'
		aAdd( aLoad, {nX++,  { "63 - Crédito Presumido Vinculada a Receita Tributada e Não Tributada"            , oEntCST:GetBaseNC('63'), oEntCST:GetRecNC('63')} } )//'63 - Crédito Presumido Vinculada a Receita Tributada e Não Tributada'
		aAdd( aLoad, {nX++,  { "64 - Crédito Presumido Vinculada a Receita Tributada e Exportação"               , oEntCST:GetBaseNC('64'), oEntCST:GetRecNC('64')} } )//'64 - Crédito Presumido Vinculada a Receita Tributada e Exportação'
		aAdd( aLoad, {nX++,  { "65 - Crédito Presumido Vinculada a Receita Não Tributada e Exportação"           , oEntCST:GetBaseNC('65'), oEntCST:GetRecNC('65')} } )//'65 - Crédito Presumido Vinculada a Receita Não Tributada e Exportação'
		aAdd( aLoad, {nX++,  { "66 - Crédito Presumido Vinculada a Receita Tributada, Não tributada e Exportação", oEntCST:GetBaseNC('66'), oEntCST:GetRecNC('66')} } )//''66 - Crédito Presumido Vinculada a Receita Tributada, Não tributada e Exportação'
		aAdd( aLoad, {nX++,  { '',,} } )
		aAdd( aLoad, {nX++,  { Space(35)+"-- operações sem direito ao crédito",,} } )//'-- operações sem direito ao crédito'
		aAdd( aLoad, {nX++,  { '',,} } )
		aAdd( aLoad, {nX++,  { "67 - Crédito Presumido - Outras Operações"                                       , oEntCST:GetBaseNC('67'), oEntCST:GetRecNC('67')} } )//'67 - Crédito Presumido - Outras Operações'
		aAdd( aLoad, {nX++,  { "70 - Aquisição sem direito ao Credito"                                           , oEntCST:GetBaseNC('70'), oEntCST:GetRecNC('70')} } )//'70 - Aquisição sem direito ao C´redito'
		aAdd( aLoad, {nX++,  { "71 - Aquisição com Isenção"                                                      , oEntCST:GetBaseNC('71'), oEntCST:GetRecNC('71')} } )//'71 - Aquisição com Isenção'
		aAdd( aLoad, {nX++,  { "72 - Aquisição com Suspensão"                                                    , oEntCST:GetBaseNC('72'), oEntCST:GetRecNC('72')} } )//'72 - Aquisição com Suspensão'
		aAdd( aLoad, {nX++,  { "73 - Aquisição a Alíquota Zero"                                                  , oEntCST:GetBaseNC('73'), oEntCST:GetRecNC('73')} } )//'73 - Aquisição a Alíquota Zero'
		aAdd( aLoad, {nX++,  { "74 - Aquisição sem Incidência"                                                   , oEntCST:GetBaseNC('74'), oEntCST:GetRecNC('74')} } )//'74 - Aquisição sem Incidência'
		aAdd( aLoad, {nX++,  { "75 - Aquisição por Substituição Tributária"                                      , oEntCST:GetBaseNC('75'), oEntCST:GetRecNC('75')} } )//'75 - Aquisição por Substituição Tributária'
		aAdd( aLoad, {nX++,  { "98 - Outras Operações de Entrada"                                                , oEntCST:GetBaseNC('98'), oEntCST:GetRecNC('98')} } )//'98 - Outras Operações de Entrada'		
		aAdd( aLoad, {nX++,  { '',,} } )
		oEntCST	:= nil
	
	Case cTabela == 'ABA3'
		//-------------------------------------------------------------------------
		// Insere informações na terceira tela da apuração - Composição dos débitos
		//-------------------------------------------------------------------------
		
		oDebito:= COMPDEBITO():New() 	//Cria Objeto da Classe COMPDEBITO
		oDebito:SetConsol(cConsol)
		oDebito:SetDtIni(MV_PAR01)   	//Passa data de referência
		oDebito:LoadDebito(NAOCUMULAT)	//Buscar débitos Não Cumulativos
				
		aAdd( aLoad, { nX++, { '',,} } )
		aAdd( aLoad, { nX++, { Space(35)+"-- regime não cumulativo --",,} } )//'-- regime não cumulativo --'
		aAdd( aLoad, { nX++, { '',,} } )	
		aAdd( aLoad, { nX++, { "02-'Valor Total da Contribuição"                                        ,oDebito:GetTotCon(PIS)		, oDebito:GetTotCon(COF)	} })//02-'Valor Total da Contribuição'
		aAdd( aLoad, { nX++, { "03-'Valor Total dos Ajustes de Acréscimos"                              ,oDebito:GetAjuAcre(PIS)	, oDebito:GetAjuAcre(COF)	} })//03-'Valor Total dos Ajustes de Acréscimos'
		//aadd(aArray,{cTabela,nx,"",'1'})
		aAdd( aLoad, { nX++, { "04-Valor Total dos Ajustes de Redução"                                  ,oDebito:GetAjuRed(PIS)		, oDebito:GetAjuRed(COF)	} })//04-'Valor Total dos Ajustes de Redução'
		//aadd(aArray,{cTabela,nx,"",'2'})
		aAdd( aLoad, { nX++, { "05-Valor da Contribuição Diferir no Período" + Iif(lNewProc,' +' ,'')   ,oDebito:GetDif(PIS)		, oDebito:GetDif(COF)	    } })//05-'Valor da Contribuição Diferir no Período'
		IF lNewProc
			//aadd(aArray,{cTabela,nx,"",'13'})
		EndIF
		aAdd( aLoad, { nX++, { "06-Valor Total da Contribuição Diferida em Períodos Anteriores" + Iif(lNewProc,' +' ,''),oDebito:GetDifAnt(PIS)		, oDebito:GetDifAnt(COF)		} })//06-'Valor Total da Contribuição Diferida em Períodos Anteriores'
		IF lNewProc
			//aadd(aArray,{cTabela,nx,"",'14'})
		EndIF
		aAdd( aLoad, { nX++, { "07-Valor Total da COntribuição Apurada"                                  ,oDebito:GetValDisp(PIS) , oDebito:GetValDisp(COF)	} })//07-'Valor Total da COntribuição Apurada'
		//aadd(aArray,{cTabela,nx,"",'10'})						
		
		If Year(MV_PAR01) >= 2019 .AND. lF2Z
			aAdd( aLoad, { nX++, { "Ajustes de Acréscimo de Base de Cálculo + "                          , oDebito:GetAjBsAcr(PIS) , oDebito:GetAjBsAcr(COF)} } )//'Ajustes de Acréscimo de Base de Cálculo
			//aadd(aArray,{cTabela,nx,"Ajustes de Acréscimo de Base de Cálculo",'18'})
			aAdd( aLoad, { nX++, { "Ajustes de Redução de Base de Cálculo + "                            , oDebito:GetAjBsRed(PIS) , oDebito:GetAjBsRed(COF)} } )//'Ajustes de Redução de Base de Cálculo
			//aadd(aArray,{cTabela,nx,"Ajustes de Redução de Base de Cálculo",'19'})
		EndIF
		aAdd( aLoad, { nX++, { '',,} } )		
		
		oDebito:=	nil		
		oDebito:= COMPDEBITO():New() 	//Cria Objeto da Classe COMPDEBITO
		oDebito:SetConsol(CCONSOL)
		oDebito:SetDtIni(MV_PAR01)   	//Passa data de referência
		oDebito:LoadDebito(CUMULAT)		//Buscar débitos Cumulativos		
		
		aAdd( aLoad, { nX++, { Space(35)+"-- regime cumulativo --",,} } )//'-- regime cumulativo --'
		aAdd( aLoad, { nX++, { '',,} } )
		aAdd( aLoad, { nX++, { "Valor Total da Contribuição"                                    , oDebito:GetTotCon(PIS)	, oDebito:GetTotCon(COF)		} })//'Valor Total da Contribuição'
		aAdd( aLoad, { nX++, { "Valor Total dos Ajustes de Acréscimo"                           , oDebito:GetAjuAcre(PIS)	, oDebito:GetAjuAcre(COF)	} })//'Valor Total dos Ajustes de Acréscimo'
		//aadd(aArray,{cTabela,nx,"",'3'})
		aAdd( aLoad, { nX++, { "Valor Total de Ajustes de Redução", oDebito:GetAjuRed(PIS)	    , oDebito:GetAjuRed(COF)		} })//'Valor Total de Ajustes de Redução'
		//aadd(aArray,{cTabela,nx,"",'4'})
		aAdd( aLoad, { nX++, { "Valor da Contribuição Diferir no Período" + Iif(lNewProc,' +' ,''), oDebito:GetDif(PIS)		    , oDebito:GetDif(COF)			} })//'Valor da Contribuição Diferir no Período'
		IF lNewProc
			//aadd(aArray,{cTabela,nx,"",'15'})
		EndIF
		aAdd( aLoad, { nX++, { "Valor Total da Contribuição Diferida em Períodos Anteriores" + Iif(lNewProc,' +' ,''), oDebito:GetDifAnt(PIS)	, oDebito:GetDifAnt(COF)		} })//'Valor Total da Contribuição Diferida em Períodos Anteriores'
		IF lNewProc
			//aadd(aArray,{cTabela,nx,"",'16'})
		EndIF
		aAdd( aLoad, { nX++, { "Valor Total da COntribuição Apurada", oDebito:GetValDisp(PIS)	, oDebito:GetValDisp(COF)	} })//'Valor Total da COntribuição Apurada'
		//aadd(aArray,{cTabela,nx,"",'11'})				
		
		If Year(MV_PAR01) >= 2019 .AND. lF2Z
			aAdd( aLoad, { nX++, { "Ajustes de Acréscimo de Base de Cálculo + "                  , oDebito:GetAjBsAcr(PIS)  , oDebito:GetAjBsAcr(COF)} } )//'Ajustes de Acréscimo de Base de Cálculo
			//aadd(aArray,{cTabela,nx,"Ajustes de Redução de Base de Cálculo",'20'})
			aAdd( aLoad, { nX++, { "Ajustes de Redução de Base de Cálculo + "                    , oDebito:GetAjBsRed(PIS) , oDebito:GetAjBsRed(COF)} } )//'Ajustes de Redução de Base de Cálculo
			//aadd(aArray,{cTabela,nx,"Ajustes de Redução de Base de Cálculo",'21'})
		EndIF

		aAdd( aLoad, { nX++, { '',,} } ) 
		oDebito:=	nil
		
	Case cTabela == 'ABA4'	
		//---------------------------------------------------------------------------------
		// Insere informações na quarta tela da apuração - Composição dos créditos
		//---------------------------------------------------------------------------------

		//Cria Objeto de saídas por CST
		oCredito 	:= CMPCREDITO():New()	
		oCredito:SetConsol(cConsol)

		//Passa período de referência		
		oCredito:SetDtIni(MV_PAR01)
		
		//Carrega valores de saídas por CST
		oCredito:LoadCredit()	

		aAdd( aLoad, { nX++,  { '',,} } )	
		aAdd( aLoad, { nX++, { "Base de Cálculo Pelas Entradas"          , oCredito:GetBseApur(PIS)		, oCredito:GetBseApur(COF)	} } )//'Base de Cálculo Pelas Entradas'
		aAdd( aLoad, { nX++, { "Base de Cálculo Ativo Fixo - Depreciação", oCredito:GetCrdAtfD(PIS)		, oCredito:GetCrdAtfD(COF)	} } )//'Base de Cálculo Ativo Fixo - Depreciação'
		aAdd( aLoad, { nX++, { "Base de Cálculo Ativo Fixo - Aquisição"  , oCredito:GetCrdAtfA(PIS)		, oCredito:GetCrdAtfA(COF)	} } )//'Base de Cálculo Ativo Fixo - Aquisição'
		aAdd( aLoad, { nX++, { "Base de Cálculo Crédito Presumido"       , oCredito:GetCrdPres(PIS)		, oCredito:GetCrdPres(COF)	} } )//'Base de Cálculo Crédito Presumido'
		aAdd( aLoad, { nX++, { "Total da Base de Cálculo do Período"     , oCredito:GeTTotBase(PIS)		, oCredito:GeTTotBase(COF)	} } )//'Total da Base de Cálculo do Período'
		aAdd( aLoad, { nX++, { "Total da Base de Cálculo Apurada"        , oCredito:GeTBasApur(PIS)		, oCredito:GeTBasApur(COF)	} } )//'Total da Base de Cálculo Apurada'

		aAdd( aLoad, {nX++,  { '',,} } )

		aAdd( aLoad, { nX++, { "Total Do Crédito apurado"      , oCredito:GetCredApu(PIS)		, oCredito:GetCredApu(COF)	} } )//'Total Do Crédito apurado
		aAdd( aLoad, { nX++, { "Total de Ajuste de Acréscimo'" , oCredito:GeTAjuAcre(PIS)		, oCredito:GeTAjuAcre(COF)	} } )//'Total de Ajuste de Acréscimo'
		//aadd(aArray,{cTabela,nx,"",'5'})
		aAdd( aLoad, { nX++, { "Total de Ajuste de Redução"    , oCredito:GeTAjuRed(PIS)		, oCredito:GeTAjuRed(COF)	} } )//'Total de Ajuste de Redução'
		//aadd(aArray,{cTabela,nx,"",'6'})
		aAdd( aLoad, { nX++, { "Valor Total do Crédito Diferido no Período" + Iif(lNewProc,' +' ,''), oCredito:GeTVlDif(PIS)		, oCredito:GeTVlDif(COF)		} } )//'Valor Total do Crédito Diferido no Período'
		IF lNewProc
			//aadd(aArray,{cTabela,nx,"",'17'})
		EndIF
		aAdd( aLoad, { nX++, { "Valor Total do Crédito Disponível no Período" + ' + ' , oCredito:GeTVlDisp(PIS)		, oCredito:GeTVlDisp(COF)	} } )//'Valor Total do Crédito Disponível no Período'
		//aadd(aArray,{cTabela,nx,"",'12'})		
		aAdd( aLoad, { nX++, { '',,} } )
		oCredito:=	nil
		
	Case cTabela == 'ABA5'	
	
		//---------------------------------
		// CRIA OBJETO DE PIS PARA APURAÇÃO
		//---------------------------------		
		//Cria objeto da apuração para o PIS
		oApurPIS	:= APURPISCOF():New()
		oApurPIS:SetConsol(cConsol)	

		//Passa data inicial
		oApurPIS:SetRegime(cReg)
		oApurPIS:SetDtIni(MV_PAR01)
		oApurPIS:SetGrvDup(iif(LCARREGA,'','1'))

		//Apura o PIS do período
		//Carrega as informações no objeto
		oApurPIS:setPCrdFut(!cReg == "3") //Somente irá processsar valores de créditos para próximo período se não for regime de caixa
		oApurPIS:setSeqTrib(cSeqTrib)
		oApurPIS:LoadApurPC(PIS)

		//------------------------------------
		// CRIA OBJETO DA COFINS PARA APURAÇÃO
		//------------------------------------
		//Cria objeto da apuração para a COFINS
		oApurCof	:= APURPISCOF():New()	
		oApurCof:SetConsol(cConsol)
		//Passa data inicial
		oApurCof:SetRegime(cReg)
		oApurCof:SetDtIni(MV_PAR01)
		oApurCof:SetGrvDup(iif(LCARREGA,'','1'))

		//Apura o PIS do período		
		//Carrega as informações no objeto
		oApurCof:setPCrdFut(!cReg == "3") //Somente irá processsar valores de créditos para próximo período se não for regime de caixa		
		oApurCof:setSeqTrib(oApurPIS:getSeqTrib())
		oApurCof:LoadApurPC(COF)
						
					
		//------------------------------------------------------------------------------------------
		// Insere informações na quinta tela (parte superior)da apuração - Apuração de PIS e COFINS
		//------------------------------------------------------------------------------------------
		aAdd( aLoad, { nX++,  { '',,} } )	
		aAdd( aLoad, { nX++, { Space(35)+"-- Regime não Cumulativo --",,} } )//'-- Regime não Cumulativo --'		
		aAdd( aLoad, { nX++,  { '',,}})
		aAdd( aLoad, { nX++, { "Valor Total da Contribuição'", oApurPIS:GetVlContr(NAOCUMULAT)	, oApurCof:GetVlContr(NAOCUMULAT)} } )//'Valor Total da Contribuição'
		aAdd( aLoad, { nX++, { "Valor do Crédito Descontado - Período Anterior'"                , oApurPIS:GetCrdAnt(NAOCUMULAT)		, oApurCof:GetCrdAnt(NAOCUMULAT)} } )//'Valor do Crédito Descontado - Período Anterior'
		aAdd( aLoad, { nX++, { "Valor do Crédito Descontado - Período Atual'"                   , oApurPIS:GetCrdAtu(NAOCUMULAT)		, oApurCof:GetCrdAtu(NAOCUMULAT)} } )//'Valor do Crédito Descontado - Período Atual'
		aAdd( aLoad, { nX++, { "Valor da Contribuição Devida"                                   , oApurPIS:GetConDev(NAOCUMULAT)		, oApurCof:GetConDev(NAOCUMULAT)} } )//'Valor da Contribuição Devida'
		aAdd( aLoad, { nX++, { "Valor Retido na Fonte - Período Anterior"                       , oApurPIS:GetRetAnt(NAOCUMULAT)		, oApurCof:GetRetAnt(NAOCUMULAT)} } )//'Valor Retido na Fonte - Período Anterior'
		aAdd( aLoad, { nX++, { "Valor Retido na Fonte - Período Atual"                          , oApurPIS:GetRetAtu(NAOCUMULAT)		, oApurCof:GetRetAtu(NAOCUMULAT)} } )//'Valor Retido na Fonte - Período Atual'
		aAdd( aLoad, { nX++, { "Outras Deduções no Período"                                     , oApurPIS:GetOutDed(NAOCUMULAT)		, oApurCof:GetOutDed(NAOCUMULAT)} } )//'Outras Deduções no Período'
		aAdd( aLoad, { nX++, { "Valor da Contribuição Não Cumulativa a Recolher'"               , oApurPIS:GetVlRecol(NAOCUMULAT)		, oApurCof:GetVlRecol(NAOCUMULAT)} } )//'Valor da Contribuição Não Cumulativa a Recolher'
		aAdd( aLoad, { nX++,  { '',,} } )
		aAdd( aLoad, { nX++, { "Saldo de Crédito a Transportar para próximo período'" + ' + '   , oApurPIS:GetSldCrd(NAOCUMULAT)		, oApurCof:GetSldCrd(NAOCUMULAT)} } )//'Saldo de Crédito a Transportar para próximo período'
		//aadd(aArray,{cTabela,nx,"",'7'})
		aAdd( aLoad, { nX++, { "Saldo de Retenção a Transportar para próximo período'" + ' + '  , oApurPIS:GetSldRet(NAOCUMULAT)		, oApurCof:GetSldRet(NAOCUMULAT)} } )//'Saldo de Retenção a Transportar para próximo período'
		//aadd(aArray,{cTabela,nx,"",'8'})		
		aAdd( aLoad, { nX++,  { '',,} } )	
		aAdd( aLoad, { nX++, { Space(35)+"-- Regime  Cumulativo --",,} } )//'-- Regime  Cumulativo --'
		aAdd( aLoad, { nX++,  { '',,} } )
		aAdd( aLoad, { nX++, { "Valor Total da Contribuição"                                     , oApurPIS:GetVlContr(CUMULAT), oApurCof:GetVlContr(CUMULAT)} } )//'Valor Total da Contribuição'		
		aAdd( aLoad, { nX++, { "Valor Retido na Fonte - Período Anterior"                        , oApurPIS:GetRetAnt(CUMULAT) , oApurCof:GetRetAnt(CUMULAT)}  } )//'Valor Retido na Fonte - Período Anterior'
		aAdd( aLoad, { nX++, { "Valor Retido na Fonte - Período Atual"                           , oApurPIS:GetRetAtu(CUMULAT) , oApurCof:GetRetAtu(CUMULAT)}  } )//'Valor Retido na Fonte - Período Atual'
		aAdd( aLoad, { nX++, { "Outras Deduções no Período"                                      , oApurPIS:GetOutDed(CUMULAT) , oApurCof:GetOutDed(CUMULAT)}  } )//'Outras Deduções no Período'
		aAdd( aLoad, { nX++, { "Valor da Contribuição Não Cumulativa a Recolher"                 , oApurPIS:GetVlRecol(CUMULAT), oApurCof:GetVlRecol(CUMULAT)} } )//'Valor da Contribuição Não Cumulativa a Recolher'		
		aAdd( aLoad, { nX++,  { '',,} } )
		aAdd( aLoad, { nX++, { "Saldo de Retenção a Transportar para próximo período" + ' + '    , oApurPIS:GetSldRet(CUMULAT) , oApurCof:GetSldRet(CUMULAT)} } )//'Saldo de Retenção a Transportar para próximo período'
		//aadd(aArray,{cTabela,nx,"",'9'})
		aAdd( aLoad, { nX++,  { '',,} } )	
	
	Case cTabela == 'ABA5A'
		
		//------------------------------------
		// CRIA OBJETO DA COFINS PARA APURAÇÃO
		//------------------------------------
		//Cria objeto da apuração para a COFINS
		oGuias	:= APURPISCOF():New()
		oGuias:SetConsol(cConsol)	
		//Passa data inicial
		oGuias:SetRegime(cReg)
		oGuias:SetDtIni(MV_PAR01)			
		//Carrega as informações no objeto
		aGuias	:= oGuias:LoadRecolh()
				
		//------------------------------------------------------------------------------------------
		// Insere informações na quinta tela (parte inferior)da apuração - Apuração de PIS e COFINS
		//------------------------------------------------------------------------------------------
		aAdd( aLoad, { nX++,  { '',,,} } )
		aAdd( aLoad, { nX++,  {Space(15)+ "-- Recolhimento dos Tributos --",,,} } )//'-- Recolhimento dos Tributos --'
		aAdd( aLoad, { nX++,  { '',,,} } )
		
		For nCont	:= 1 to Len(aGuias)
			If aGuias[nCont][1] == '1'
				aAdd( aLoad, { nX++, { '1- ' + Iif(Empty(aGuias[nCont][5]),"PIS - Não Cumulativo" , aGuias[nCont][5]) , aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'PIS - Não Cumulativo'
			ElseIf aGuias[nCont][1] == '2'
				aAdd( aLoad, { nX++, { '2- ' + Iif(Empty(aGuias[nCont][5]),"PIS - Cumulativo" , aGuias[nCont][5]), aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'PIS - Cumulativo'			
			ElseIf aGuias[nCont][1] == '3'
				aAdd( aLoad, { nX++, { '3- ' + Iif(Empty(aGuias[nCont][5]),"COFINS - Não Cumulativo" , aGuias[nCont][5]), aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'COFINS - Não Cumulativo'
			ElseIf aGuias[nCont][1] == '4'
				aAdd( aLoad, { nX++, { '4- ' + Iif(Empty(aGuias[nCont][5]),"COFINS - Cumulativo" , aGuias[nCont][5]), aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'COFINS - Cumulativo'			
			ElseIf Len(aGuias[nCont]) >= 7 .AND. aGuias[nCont][7]
				//As informações de CPRB já foram gravadas na CL3, serão somente carregadas
				aAdd( aLoad, { nX++, { aGuias[nCont][1] + '- ' +  aGuias[nCont][5], aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'COFINS - Cumulativo'
				lProcCPRB	:= .T.				
			Else
				//Aqui serão adicionadas os códigos de receitas conforme regra cadastrada pelo usuário. As linhas de 1 a 4 são tratamento legado, a partir da 4 são conforme regras do usuário
				aAdd( aLoad, { nX++, { aGuias[nCont][1] + '- ' +  aGuias[nCont][5], aGuias[nCont][2], aGuias[nCont][3],aGuias[nCont][4]} } )//'COFINS - Cumulativo'
			EndIF			
		Next nCont
		
		IF !lProcCPRB
			//Cria Objeto da CPRB
			oCPRB 	:= CPRBEFD():New()	
			oCPRB:SetConsol(cConsol)

			//Passa período de referência		
			oCPRB:SetDtIni(MV_PAR01)
			
			//Carrega os valores já processados de CPRB
			oCPRB:LoadCPRB()
					
			//-----------------------------------------------------
			// Insere informações na quinta tela (parte inferior) da apuração - CPRB
			//-----------------------------------------------------
			if oCPRB:GetCPRBPag() > 0
				
				aDados := oCPRB:GetaCodRec()
				
				for i := 1 to len(aDados)
				
					aAdd( aLoad, { nX++, { alltrim(str(nCont)) + '- CPRB' , aDados[i][1],  aDados[i][5] , CTOD("  /  /    ") } } )//' CRB '
					
					nCont += 1
					
				next
				
			endif
		EndIF
		
		aAdd( aLoad, { nX++,  { '',,,} } )		
	
	Case cTabela == 'ABA6'


		oPisFolha	:= APURPISCOF():New()
		oPisFolha:SetConsol(cConsol)
		oPisFolha:SetRegime(cReg)
		oPisFolha:SetDtIni(MV_PAR01)
		oPisFolha:LoadPisFol()
		//----------------------------------------------------------------------
		// Insere informações na sexta tela da apuração - PIS - Folha de salário
		//----------------------------------------------------------------------
		aAdd( aLoad, { nX++,  { '',} } )	
		aAdd( aLoad, { nX++, { "Valor Total da Folha de Salário"           , oPisFolha:GetTotFolh()} } )//'Valor Total da Folha de Salário'	
		aAdd( aLoad, { nX++, { "Valor Total da Exclusão da Base de Cálculo", oPisFolha:GetExlFolh()} } )//'Valor Total da Exclusão da Base de Cálculo'		
		aAdd( aLoad, { nX++, { "Valor Total da Base de Cálculo"            , oPisFolha:GetBCFolha()} } )//'Valor Total da Base de Cálculo'		
		aAdd( aLoad, { nX++, { "Valor de PIS a Recolher"                   , oPisFolha:GetPisFolh()} } )//'Valor de PIS a Recolher'
		aAdd( aLoad, { nX++,  { '',} } )
	
	Case cTabela == 'ABA7'

		//Cria Objeto da CPRB
		oCPRB 	:= CPRBEFD():New()	
		oCPRB:SetConsol(cConsol)
		
		//Passa período de referência		
		oCPRB:SetDtIni(MV_PAR01)
		
		//Carrega os valores já processados de CPRB
		oCPRB:LoadCPRB()

		//-----------------------------------------------------
		// Insere informações na sétima tela da apuração - CPRB
		//-----------------------------------------------------
		aAdd( aLoad, { nX++,  { '',} } )	

		aAdd( aLoad, { nX++, { 'Total da Receita Bruta'                           , oCPRB:GetVlBrut()} } )
		aAdd( aLoad, { nX++, { 'Total da Receita incidente a CPRB'                , oCPRB:GetVlAtiv()} } )		
		aAdd( aLoad, { nX++, { 'Total das Exclusões das Receitas incidente a CPRB', oCPRB:GetVlExcl()} } )		
		aAdd( aLoad, { nX++, { 'Total da Base de Cálculo'                         , oCPRB:GetBase()} } )	
		aAdd( aLoad, { nX++, { '',} } )
		aAdd( aLoad, { nX++, { "Valor Total da COntribuição Apurada"   , oCPRB:GetTotCon()} } )//'Valor Total da COntribuição Apurada'	
		aAdd( aLoad, { nX++, { "Valor Total dos Ajustes de Redução"    , oCPRB:GetAjusRed()} } )//'Valor Total dos Ajustes de Redução'		
		aAdd( aLoad, { nX++, { "Valor Total dos Ajustes de Acréscimo"  , oCPRB:GetAjusAcr()} } )//'Valor Total dos Ajustes de Acréscimo'		
		aAdd( aLoad, { nX++, { "Valor Total da Contribuição a Recolher", oCPRB:GetCPRBPag()} } )//'Valor Total da Contribuição a Recolher'
		aAdd( aLoad, { nX++, { '',} } )
EndCase 

Return (aLoad)
