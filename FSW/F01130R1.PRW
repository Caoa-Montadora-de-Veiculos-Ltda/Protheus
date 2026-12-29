#Include "Totvs.ch"
#Include "Report.ch"

/*/{Protheus.doc} F01130R1
	Relatorio Logs com erros na importação de notas via xml
	@type 		User Function
	@author		Ronaldo Dantas
	@since 		14/07/2025
	@version 	12.2410
	@return 	Nil
	@history	14/10/2026, Cancelamento do ParamBox nao chama PrintDialog com oReport nulo
/*/

User Function F01130R1()

	Private oReport 	As object
	Private aSelFil	   	As Array

	oReport := ReportDef()	
	If ValType(oReport) == "O"	
		oReport:PrintDialog()
		FreeObj(oReport)
	EndIf

Return

/*/{Protheus.doc} ReportDef
	Definição do Relatório
	@type 		Static Function
	@author		Ronaldo Dantas
	@since 		14/07/2025
	@version 	12.2410
	@param 		Nil
	@return 	oReport
/*/
Static Function ReportDef()

	Local aRet		    As array
    Local aParamBox     As array
	Local oSection1	    As object
    Local oReport       As object
    Local cAliasZ11     As character
    
	//Atribuindoi valor na variável
    aParamBox   := {}
    aRet        := {}
	cAliasZ11	:= ''
	oReport		:= Nil

    aAdd(aParamBox, {1,"Filial de:"     ,Space(TamSX3("Z11_FILIAL")[1]) ,"@!"   ," ","SM0"  ," ",50 ,.F.})
    aAdd(aParamBox, {1,"Filial ate:"    ,Space(TamSX3("Z11_FILIAL")[1]) ,"@!"   ," ","SM0"  ," ",50 ,.F.})
    AAdd(aParamBox, {1,"Emissao de:"   ,CToD("")                       	,"@D"   ," "," "    ," ",50 ,.F.})
    AAdd(aParamBox, {1,"Emissao Ate:"  ,CToD("")                       	,"@D"   ," "," "    ," ",50 ,.F.})
    AAdd(aParamBox, {1,"Cliente de "   , Space(06)                     	,"@!"   ,   ,"SA1"  ,   ,070,.F.})
    AAdd(aParamBox, {1,"Cliente ate"   , Space(06)                     	,"@!"   ,   ,"SA1"  ,   ,070,.F.})
	AAdd(aParamBox, {1,"Numero NF de"  , Space(09) 		            	,"@!"   ,   ,"SF2"  ,   ,070,.F.})
	AAdd(aParamBox, {1,"Numero NF  até", Space(09) 		            	,"@!"   ,   ,"SF2"  ,   ,070,.F.})    


    If ParamBox(aParambox,"Filtro de Log c/ erro", @aRet,,,.T.,0,0,,,.T.,.F.)

        oReport := TReport():New("F01130R1", "Relatório Logs com erros", '', {|oReport|PrintReport(oReport,cAliasZ11,aRet)},;
		"LOGs de ERROs na importação", .F.)

        oReport:SetEdit(.F.)             // F=Bloqueia personalizar
        oReport:NoUserFilter()           // nao permite criar Filtro de usuario
        oReport:DisableOrientation()     // não permite alterar a orientação da pagina
        oReport:HideParamPage()          // Oculta a impressao da pagina de parametros.
        oReport:nFontBody        := 8    // Define o tamanho da fonte.
        oReport:nLineHeight      := 30   // Define a altura da linha.
        oReport:oPage:nPaperSize := 9    // 9 = A4
        oReport:SetPortrait()            //SetLandScape()

        oSection1:= TRSection():New(oReport, FwXFilial("Z11"))
        oSection1:SetHeaderSection(.T.)
        oSection1:SetHeaderPage(.F.)
        oSection1:SetLineBreak(.F.)

        TRCell():New(oSection1, "FILIAL"		, "", "FILIAL"			, "" , 15, .F.,/*bc*/,"LEFT"  ,.T.,"LEFT"  , , ,.T., , ,.F.)
        TRCell():New(oSection1, "CLIENTE"		, "", "CLIENTE"			, "" , 06, .F.,/*bc*/,"LEFT"  ,.T.,"LEFT"  , , ,.T., , ,.F.)
        TRCell():New(oSection1, "EMISSAO"		, "", "EMISSAO"		    , "" , 10, .F.,/*bc*/,"LEFT"  ,.T.,"LEFT"  , , ,.T., , ,.F.)
        TRCell():New(oSection1, "NOTA"	        , "", "NOTA"			, "" , 09, .F.,/*bc*/,"LEFT"  ,.T.,"LEFT"  , , ,.T., , ,.F.)
        TRCell():New(oSection1, "LOG"		    , "", "LOG"		        , "" ,200, .F.,/*bc*/,"LEFT"  ,.T.,"LEFT"  , , ,.T., , ,.F.)

    EndIf    

Return oReport

/*/{Protheus.doc} PrintReport
	Impressão do Relatório
	@type		Static Function
	@author		Ronaldo Dantas
	@since 		14/07/2025
	@version 	12.2410
	@param		oReport, object, TReport()
	@return		lRet, Logical, .T. = Impresso / .F. = Cancelado
/*/
Static Function PrintReport(oReport,cAliasZ11,aRet)

    //Declarando variaveis
	Local oSection1		As object
	Local oFwMsExcel	As object
	Local oExcelApp		As object 
    Local aArea			As array
	Local aDados		As array
	Local cCab			As character
	Local _cSec			As character
	Local cArquivo		As character
    Local cWhere		As character
    Local cFil		    As character
    Local cClient	    As character
    Local cEmissao	    As character
    Local cNota		    As character
    Local cLog	        As character
	Local cMsgRet		As character
	Local cMsg			As character
	Local cAppName		As character 
	Local lRet			As logical
	Local lPlanilha		As logical
	Local lExcelInst	As logical
	Local nQtdReg		As numeric
    Local nContador     As numeric
	Local i				As numeric

    //Atribuindo valores nas variáveis
    oSection1	:= oReport:Section(1)
    aArea		:= FWGetArea()
	aDados 		:= {}
    cAliasZ11   := GetNextAlias()
    lRet		:= .T.
    cCab		:= "Relatório Logs com erros"
    _cSec		:= "CAOA  "
    oFwMsExcel	:= Nil
    cArquivo	:= GetTempPath() + GetNextAlias() + ".xml"
    lPlanilha	:= oReport:nDevice == 4 //impressão em planilha
    cWhere		:= ""
    cFil		:= ""
    cClient	    := ""
    cEmissao	:= ""
    cNota		:= ""
    cLog	    := "" 
	cMsgRet		:= ""
	cMsg		:= ""
    nQtdReg		:= 0
    nContador   := 0
	i			:= 0
    cAppName 	:= "MsExcel"
    lExcelInst	:= .F.
    oExcelApp 	:= Nil

	// Tenta criar uma instância do objeto OLE para o Excel
    oExcelApp := ApOleClient(cAppName)

    // Se o objeto não for nulo, significa que o Excel foi encontrado e instanciado com sucesso
    If oExcelApp <> Nil
        lExcelInst := .T.
    Endif

	If !lExcelInst
		MsgStop("Excel não instalado!")
		FWRestArea(aArea)
		Freeobj(oSection1)
		Freeobj(oExcelApp)
		Return(lRet)
	EndIf

	//Se gerar como não planilha
	If !lPlanilha
		oSection1 := oReport:Section(1)
	EndIf

	// Filtro do parambox
    cWhere	+=  " Z11.Z11_FILIAL BETWEEN '" + aRet[1] +  "' AND '" + aRet[2] + "'"
    cWhere	+=  " AND Z11.Z11_EMISSA BETWEEN '" + DTOS(aRet[3]) +  "' AND '" + DTOS(aRet[4]) + "'"
    cWhere	+=  " AND Z11.Z11_CODCLI BETWEEN '" + aRet[5] +  "' AND '" + aRet[6] + "'"
    cWhere	+=  " AND Z11.Z11_NOTA BETWEEN '" + aRet[7] +  "' AND '" + aRet[8] + "'"

    cWhere	:= 	"%" + cWhere + "%"

	//Atribuindo a query no objeto
    oSection1:BeginQuery()

	//Executa a query com o alias no banco
    BeginSql Alias cAliasZ11

        Select  Z11_FILIAL,
                Z11_CODCLI,
                Z11_LOJA,
                Z11_NOTA,
                Z11_SERIE,
                Z11_EMISSA,
				TRIM(REPLACE(REPLACE(UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(Z11.Z11_ERRO, 1024, 1)), CHR(13), ' '), CHR(10), ' ')) AS Z11_ERRO
				
        From 
                %Table:Z11% Z11
        Where
                Z11.%notDel%
                AND %Exp:cWhere%
				AND Z11_STATUS = '9'

	EndSql

	//Fecha a atribuição da query no objeto
	oSection1:EndQuery()

	//Posiciona no primeiro registro da query
    (cAliasZ11)->(DbGoTop())

	//Verifica se retornou dados na query
    If !(cAliasZ11)->(EoF())
        nQtdReg++
		If !lPlanilha
			oReport:PrintText(" ")
			oReport:SkipLine()
			oReport:SetMeter(nQtdReg)
		Else
			oFwMsExcel := FwMSExcel():New()
			oFwMsExcel:SetFontSize(10)                 //Tamanho Geral da Fonte
			oFwMsExcel:SetFont("Arial")
			cFil		:= GetSX3Cache("Z11_FILIAL",	"X3_TITULO")
			cClient	    := GetSX3Cache("Z11_CODCLI",	"X3_TITULO")
			cEmissao	:= GetSX3Cache("Z11_EMISSA",	"X3_TITULO")
			cNota		:= GetSX3Cache("Z11_NOTA",		"X3_TITULO")
			cLog	    := GetSX3Cache("Z11_ERRO",		"X3_TITULO")

			oFwMsExcel:AddworkSheet(_cSec)
			//Criando a Tabela
			oFwMsExcel:AddTable(_cSec, cCab )

			//Criando Colunas,
			oFwMsExcel:AddColumn(_cSec, cCab , "Filial"				,1, 1) //1 = Modo Texto
			oFwMsExcel:AddColumn(_cSec, cCab , cClient				,1, 1)
			oFwMsExcel:AddColumn(_cSec, cCab , cEmissao				,2, 1)
			oFwMsExcel:AddColumn(_cSec, cCab , cNota				,1, 1)
			oFwMsExcel:AddColumn(_cSec, cCab , cLog					,1, 1)

		EndIf

		//Percorrendo os registros do resultado da query	
		While !(cAliasZ11)->(EoF())
			nContador++

			//Retirando espaços em branco do campo memo
			cMsgRet := Alltrim((cAliasZ11)->Z11_ERRO)

			If !lPlanilha //impressão diferente de em planilha
				oSection1:Init()
				oSection1:Cell("FILIAL"     ):SetValue((cAliasZ11)->Z11_FILIAL)
				oSection1:Cell("CLIENTE"    ):SetValue((cAliasZ11)->Z11_CODCLI)
				oSection1:Cell("EMISSAO"    ):SetValue((cAliasZ11)->Z11_EMISSA)
				oSection1:Cell("NOTA"       ):SetValue((cAliasZ11)->Z11_NOTA)
				oSection1:Cell("LOG"        ):SetValue((cAliasZ11)->Z11_ERRO)

				oSection1:PrintLine()
				oReport:ThinLine()
				oReport:IncMeter()
			Else

				//Retira os demais espaços na string quando pula de linha
				While At("  ", cMsgRet) > 0
					cMsgRet := StrTran(cMsgRet, "  ", "")
				End

				cMsg := ''
				//Tratativa na string do resultado do campo memo
				aDados := U_CaoaMToA(cMsgRet, 100, , .T.)

				//Percorrendo as linhas geradas
				For i := 1 To Len(aDados)
					 cMsg += aDados[i]  + CRLF
				Next							

				//Atribuindo os valores nas colunas do excell
				oFwMsExcel:AddRow(_cSec, cCab,{;
					(cAliasZ11)->Z11_FILIAL,;
					(cAliasZ11)->Z11_CODCLI,;
					(cAliasZ11)->Z11_EMISSA,;
					(cAliasZ11)->Z11_NOTA,;
					cMsg;
           		 })
			EndIf
			(cAliasZ11)->(DbSkip())
		End

		If !lPlanilha //impressão diferente de em planilha
			oSection1:Finish()
			oReport:EndPage(.T.)
		Else
			oFwMsExcel:Activate()
			oFwMsExcel:GetXMLFile(cArquivo)

			If !lExcelInst
				MsgStop("Excel não instalado!")
				FWRestArea(aArea)
				Freeobj(oSection1)
				Freeobj(oExcelApp)
				(cAliasZ11)->(DbCloseArea())
				Return(lRet)	
			Else			

				//Abrindo o excel e abrindo o arquivo xml
				oExcel := MsExcel():New()		//Abre uma nova conexão com Excel
				oExcel:WorkBooks:Open(cArquivo)	//Abre uma planilha
				oExcel:SetVisible(.T.)			//Visualiza a planilha
				oExcel:DeStroy()
			EndIf	
		EndIf
	Else
		Help(,, "ATENÇÃO",, "Nenhum registro foi encontrado.", 1, 0,,,,,, {"Informe um filtro diferente e tente novamente."})
		lRet := .F.
	EndIf

	(cAliasZ11)->(DbCloseArea())

	FWRestArea(aArea)

Return (IIf(lPlanilha, .F., lRet))

/*/{Protheus.doc} CaoaMToA
	Função Memo To Array, que quebra um texto em um array conforme número de colunas
@author Ronaldo Dantas
@since 15/07/2025
@version 12.2410
/*/
User Function CaoaMToA(cTexto, nMaxCol, cQuebra, lTiraBra)
	//Declarando variáveis
    Local aArea     := FWGetArea()
    Local aTexto    := {}
    Local aAux      := {}
    Local nAtu      := 0
	Local nUltPos	:= 0

	//Variáveis Default
    Default cTexto  	:= ''
    Default nMaxCol 	:= 80
    Default cQuebra 	:= ';'
    Default lTiraBra	:= .T.
 
    //Quebrando o Array, conforme -Enter-
    aAux:= StrTokArr(cTexto,Chr(13))
     
    //Correndo o Array e retirando o tabulamento
    For nAtu:=1 TO Len(aAux)
        aAux[nAtu]:=StrTran(aAux[nAtu],Chr(10),'')
    Next
     
    //Correndo as linhas quebradas
    For nAtu:=1 To Len(aAux)  
        //Se o tamanho de Texto, for maior que o número de colunas
        If (Len(aAux[nAtu]) > nMaxCol)        
            //Enquanto o Tamanho for Maior
            While (Len(aAux[nAtu]) > nMaxCol)
                //Pegando a quebra conforme texto por parâmetro
                nUltPos:=RAt(cQuebra,SubStr(aAux[nAtu],1,nMaxCol))                
                //Caso não tenha, a última posição será o último espaço em branco encontrado
                If nUltPos == 0
                    nUltPos:=Rat(' ',SubStr(aAux[nAtu],1,nMaxCol))
                EndIf                
                //Se não encontrar espaço em branco, a última posição será a coluna máxima
                If(nUltPos==0)
                    nUltPos:=nMaxCol
                EndIf  
                //Adicionando Parte da Sring (de 1 até a Úlima posição válida)
                aAdd(aTexto,SubStr(aAux[nAtu],1,nUltPos))
                //Quebrando o resto da String
                aAux[nAtu] := SubStr(aAux[nAtu], nUltPos+1, Len(aAux[nAtu]))
            EndDo     
            //Adicionando o que sobrou
            aAdd(aTexto,aAux[nAtu])
        Else
            //Se for menor que o Máximo de colunas, adiciona o texto
            aAdd(aTexto,aAux[nAtu])
        EndIf
    Next
     
    //Se for para tirar os brancos
    If lTiraBra
        //Percorrendo as linhas do texto e aplica o AllTrim
        For nAtu:=1 To Len(aTexto)
            aTexto[nAtu] := Alltrim(aTexto[nAtu])
        Next
    EndIf
     
    FWRestArea(aArea)

Return aTexto
