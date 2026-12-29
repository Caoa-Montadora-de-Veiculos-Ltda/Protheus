#Include "PROTHEUS.CH"
#include "Fileio.ch"
#Include "TOTVS.CH"
/*/{Protheus.doc} CAFINM01
description Consulta de Arquivos Cnab
@type function
@version
@author LUCIANO GARCIA
@since 21/05/2025
@param cPasta, character, param_description
@param cMascara, character, param_description
@param dAPartir, date, param_description
@return variant, return_description
/*/
User Function CAFINM01()

    Private targetDir  := ''
    Private cPastaRz   := ''
    Private aArquivos  := {}
    Private cXPatch    := ""
    Private dIni       := CtoD("  /  /  ")
    Private dFim       := CtoD("  /  /  ")

    CAFIN01H()

    cXPatch := SuperGetMv("CA_PATH", .F., "")

    if Empty(cXPatch)
        targetDir  := cGetFile('*.*', 'Todos os Arquivos', 1, 'C:\', .F., nOR(GETF_LOCALHARD, GETF_LOCALFLOPPY, GETF_RETDIRECTORY), .T., .T.)
        cPasta     := targetdir
        cPastaRz   := targetdir //--Variavel criada para não deixar o programa voltar para o RAIZ
    else
        cPasta   := cXPatch
        cPastaRz := cXPatch
    endif

    if Empty(cPasta)
        return
    endif

    lContinua := .t.

    While lContinua
        CAFIN01E()
    enddo

RETURN

/*/{Protheus.doc} CAFIN01A
description
@type function
@version
@author Luciano Garcia / Ajuste Patini
@since 12/24/2024
@return variant, return_description
/*/
Static Function CAFIN01A()

    Local cArquivo := cPasta + aList[oList:NAT,1]
    Local cArqLocal := ""
    Local cPastaTemp := GetTempPath()
    
    // Se for arquivo (tem extensao), copia para pasta local e abre
    If "." $ aList[oList:NAT,1] .and. !Empty(aList[oList:NAT,1]) .and. alltrim(upper(aList[oList:NAT,1])) <> "PASTA EM BRANCO"
        If File(cArquivo)
            cArqLocal := cPastaTemp + aList[oList:NAT,1]
            
            If CpyS2T(cArquivo, cPastaTemp, .F.)
                ShellExecute("open", cArqLocal, "", "", 1)
            Else
                MsgStop("Erro ao copiar arquivo para pasta temporaria", "Erro")
            EndIf
        EndIf
        Return
    EndIf
    
    Do Case
        Case at("REMESSA", (cPasta+Upper(aList[oList:NAT,1]))) > 0 .and. "." $ (cPasta+Upper(aList[oList:NAT,1])) .or.;
                at("ERRO", (cPasta+Upper(aList[oList:NAT,1]))) > 0 .and. "." $ (cPasta+Upper(aList[oList:NAT,1]))
            CAFIN01B() // Remessa
        Case at("RETORNO", (cPasta+Upper(aList[oList:NAT,1]))) > 0 .and. "." $ (cPasta+Upper(aList[oList:NAT,1]))
            CAFIN01D() // Retorno
        Otherwise
            if !Empty(aList[oList:NAT,1]) .and. alltrim(upper(aList[oList:NAT,1])) <> "PASTA EM BRANCO"
                cPasta += aList[oList:NAT,1]+'\'
                oDlg1:End()
                RETURN
            endif
    Endcase

return

/*/{Protheus.doc} CAFIN01B
description
@type function
@version
@author Luciano Garcia
@since 12/23/2024
@return variant, return_description
/*/
Static FUNCTION CAFIN01B()

    LOCAL oButton1
    LOCAL oListBox1
    LOCAL aTxtcnab  := {}
    LOCAL cArqSel   := ""
    LOCAL cString   := ""
    LOCAL nListBox1 := 1

    Static oDlg3

    //--Pegando o arquivo do array através do oList
    cArqSel := cPasta + aList[oList:NAT,1]

    nHandle := FOPEN(cArqSel, FO_READWRITE + FO_SHARED) // Arquivo TXT
    FRead(nHandle, cString, 5000)
    aTxtcnab := FWTxt2Array(cString, 500)

    DEFINE MSDIALOG oDlg3 TITLE "Visualizacao de Arquivo Texto" FROM 100, 020  TO 600, 1345 COLORS 0, 16777215 PIXEL

    @ 005, 012 LISTBOX oListBox1 VAR nListBox1 ITEMS aTxtcnab SIZE 640, 220 OF oDlg3 COLORS 0, 16777215 PIXEL // @ 046, 012
    @ 231, 300 BUTTON oButton1 PROMPT "Voltar" SIZE 037, 012 OF oDlg3 PIXEL OF Action(oDlg3:End())

    ACTIVATE MSDIALOG oDlg3 // CENTERED

RETURN

/*/{Protheus.doc} CAFIN01C
description
@type function
@version
@author LUCIANO GARCIA
@since 12/27/2024
@return variant, return_description
/*/
Static Function CAFIN01C()

    Local nCont2 := 0
   
    //-----------------------------------
    //--Nao permite voltar um nivel antes
    //-----------------------------------
    if !alltrim(cPasta) == Alltrim(cPastaRz)
        cPasta := Subs(cPasta,1,len(cPasta)-1)
        nCont := len(cPasta)
        For nCont2 := 1 to len(cPasta)
            if subs(cPasta,nCont,1) = '\'
                exit
            Endif
            cPasta := Subs(cPasta,1,--nCont)
        Next
        oDlg1:End()
    Endif

return

/*/{Protheus.doc} CAFIN01D
description - Francesinha
@type function
@version
@author Luciano Garica
@since 12/16/2024
@return variant, return_description
/*/
Static Function CAFIN01D()

    Local nCont, nPos := 0
    Local cString     := ""
    Local aRet        := {}
    Local aRet2       := {}
    Local aImp        := {}
    Local oList2
    Local aList2      := {}
    Local cArqSel     := ""
    Local cParam1     := ""
    Local xTam2       := {}

    if !"RETORNO" $ Upper(cPasta)
        return
    Endif

    IF "AP" $ upper(cPasta) //-- Contas a pagar e pegar modelo 2
        cArqSel := cPasta + aList[oList:NAT,1]
        Do Case
            Case "BRADESCO" $ Upper(cPasta)
                cparam1 := "CA_BRADP"
            Case "ITAU" $ Upper(cPasta)
                cparam1 := "CA_ITAUP"
            Case "CAIXA" $ Upper(cPasta)
                cparam1 := "CA_CAIXAP"
            Case "SANTANDER" $ Upper(cPasta)
                cparam1 := "CA_SANTAP"
        Endcase
        cParam1 := SuperGetMv((cParam1),.f.,"")
        if Empty(cParam1)
            MsgStop("o Parametro "+cParam1+" não foi configurado, favor solicitar a inclusão e configuração do arquivo do Banco","Parametro nao existe")
            return
        Endif
        cArqSel := cParam1
        If Empty(cArqSel)
            MsgInfo("O arquivo nao pode ser aberto","Impossivel continuar")
            return
        EndIf

        nHandle := FOPEN(cArqSel, FO_READWRITE + FO_SHARED) // Bradesco
        FRead(nHandle, cString, 250000)
        aTextoBra := FWTxt2Array(cString, 500)
        //--Arquivo de Configuração vindo do parâmetro
        for nCont := 1 to len(aTextoBra)
            if "SEGMENTO A" $ aTextoBra[nCont]
                AAdd(aRet, "21"+Subs(aTextoBra[nCont],3,2))
                exit
            Endif
        next
        //--Arquivo de Configuração vindo do parâmetro
        for nCont := 1 to len(aTextoBra)
            if aRet[1] $ aTextoBra[nCont]
                //                  1           2                           3                                   4                                                                   5 -- Casa Decimal
                aadd(aImp , {nCont, Subs(aTextoBra[nCont],5,15), val(Subs(aTextoBra[nCont],20,3)), val(Subs(aTextoBra[nCont],23,3))+1-val(Subs(aTextoBra[nCont],20,3)),val(Subs(aTextoBra[nCont],26,1))})
            Endif
        next

        nHandle2 := FOPEN(cPasta+alist[OLIST:nat,1], FO_READWRITE + FO_SHARED) // Arquivo que enviaram
        FRead(nHandle2, cString, 250000)
        aTextoArq := FWTxt2Array(cString, 500)

        fclose(nHandle)
        fclose(nHandle2)

        DEFINE MSDIALOG oDlg2 FROM 0,0 TO 520,1115 PIXEL TITLE "Consulta de Francesinha - Arquivo em analise: " + alist[OLIST:nat,1]

        //Cria objeto de Fonte que será usado no Browse
        Define Font oFont Name 'Courier New' Size 0,-12

        for nCont := 2 to len(aImp) //--Apenas 16 colunas fixas
            //          aadd(aRet2, capital(aImp[nCont,1],1,15)+space(20-len(alltrim(aImp[nCont,1]))))
            aadd(aRet2, alltrim(capital(aImp[nCont,2],1,15))+space(20-len(alltrim(aImp[nCont,2]))))
            if subs(upper(aImp[nCont,2]),1,4) = "OCOR"
                aadd(xTam2, 50)
            else
                aadd(xTam2, 20)
            endif
        next
        SEB->(DbSetOrder(1))
        nVlrP := 0
        nQtTit:= 0
        for nCont := 2 to len(aTextoArq) - 1
            xDado := {}
            nSeg  := 0
            for nPos := 1 to len(aImp)
                if alltrim(aImp[nPos,2]) = "SEGMENTO"
                    nSeg := nPos
                    exit
                endif
            next
            if nSeg > 0 //--Se for o Segmento A
                if substr(aTextoArq[nCont], aImp[nSeg, 3], aImp[nSeg, 4]) = "A"
                    nQtTit++ //--Soma a quantidade de titulos da francesinha
                    for nPos := 1 to len(aImp)
                        if nPos <> nSeg
                            Do Case
                                Case aImp[nPos,5] = 2 //casas decimais
                                    aadd(xDado, Transform(Val(substr(aTextoArq[nCont], aImp[nPos,3], aImp[nPos,4]))/100,'@e 9,999,999,999.99'))
                                    //--Adiciona o valor principal no Botao Valor total
                                    if substr(Alltrim(UPPER(aImp[nPos,2])),1,5) = 'VALOR'
                                        nVlrP += (Val(substr(aTextoArq[nCont], aImp[nPos,3], aImp[nPos,4]))/100)
                                    Endif
                                Case 'DATA' $ Upper(aImp[nPos,2])
                                    xData := substr(aTextoArq[nCont], aImp[nPos,3], aImp[nPos,4])
                                    xData := ctod(Subs(xData,1,2)+'/'+Subs(xData,3,2)+'/'+Subs(xData,5,2))
                                    aadd(xDado, xData)
                                Case substr(alltrim(Upper(aImp[nPos,2])), 1,4) = 'OCOR' //--Ocorrência
                                    xCodRet := substr(aTextoArq[nCont], aImp[nPos,3], aImp[nPos,4])
                                    xCodBco := substr(aTextoArq[nCont],1,3) //-Verificar
                                    IF SEB->(MsSeek(xFilial('SEB')+xCodBco+xCodRet+' P'))
                                        aadd(xDado, xCodRet + ' - ' +SEB->EB_DESCRI)
                                    else
                                        aadd(xDado, '99-OCORRENCIA NAO ENCONTRADA')
                                    Endif
                                Otherwise
                                    if aImp[nPos,3] - aImp[nPos,4] <= 0
                                        aadd(xDado, 0)
                                    else
                                        aadd(xDado, substr(aTextoArq[nCont], aImp[nPos,3], aImp[nPos,4]))
                                    Endif
                            Endcase
                        endif
                    next
                    aadd(aList2, aclone(xDado))
                endif
            endif
        next

        oList2:= TCBROWSE():New (,,560,220,,;
            aRet2,;
            xTam2,;
            oDlg2,,,,,{||},,oFont,,,,,.F.,,.T.,,.F.,,,)

        oList2:SetArray(aList2)

        cTexto1 := ""
        //--Ler as colunas do arquivo de retorno. Não há colunas fixas por necessidade dos bancos
        for nCont := 2 to len(aImp)
            // aList2[oList2:nAt,01]
            //    aadd(cTexto1, "aList2[oList2:nAt," + StrZero(nCont, 2) + "]")
            if Empty(cTexto1)
                cTexto1 += "aList2[oList2:nAt," + StrZero(nCont-1, 2) + "]"
            else
                cTexto1 += ", aList2[oList2:nAt," + StrZero(nCont-1, 2) + "]"
            endif
        next

        cTexto1 := "{" + cTexto1 + "}"

        oList2:bLine := {||;
            &(cTexto1);
            } // COp

        oList2:DrawSelect()
        nVlrP  := "R$ "+ Alltrim(Transform(nVlrP,'@E 999,999,999,999.99')) // Somatória do valor principal
        nQtTit := "Qt.Tit "+ Alltrim(Transform(nQtTit,'@E 9,999,999')) // Quantidade de títulos
        @ 230,150 Button nVlrP      Size 70,18 PIXEL OF oDlg2
        @ 230,240 Button nQtTit     Size 70,18 PIXEL OF oDlg2
        @ 230,330 Button "Voltar"   Size 70,18 PIXEL OF oDlg2 Action(oDlg2:End())

        ACTIVATE MSDIALOG oDlg2 CENTERED

    else
        cArqSel := cPasta + aList[oList:NAT,1]
        Do Case
            Case "BRADESCO" $ Upper(cPasta)
                cparam1 := "CA_BRAD"
            Case "ITAU" $ Upper(cPasta)
                cparam1 := "CA_ITAU"
            Case "CAIXA" $ Upper(cPasta)
                cparam1 := "CA_CAIXA"
            Case "SANTANDER" $ Upper(cPasta)
                cparam1 := "CA_SANTA"
        Endcase
        cParam1 := SuperGetMv((cParam1),.f.,"")
        if Empty(cParam1)
            MsgStop("o Parametro " + cParam1 + " não foi configurado, favor solicitar a inclusão e configuração do arquivo do Banco.","Parametro nao existe")
            return
        Endif
        cArqSel := cParam1
        If Empty(cArqSel)
            MsgInfo("O arquivo nao pode ser aberto.","Impossivel continuar")
            return
        EndIf

        nHandle := FOPEN(cArqSel, FO_READWRITE + FO_SHARED) // Bradesco
        FRead(nHandle, cString, 5000)
        aTextoBra := FWTxt2Array(cString, 500)

        for nCont := 1 to len(aTextoBra)
            xVar1 := Alltrim(substr(Upper(aTextoBra[nCont]), 2, 15))
            AAdd(aRet, {xVar1, val(substr(aTextoBra[nCont],17,3)), val(substr(aTextoBra[nCont],20,3)), val(substr(aTextoBra[nCont],23,1))})
        next

        nHandle2 := FOPEN(cPasta+alist[OLIST:nat,1], FO_READWRITE + FO_SHARED) // Arquivo que enviaram
        FRead(nHandle2, cString, 250000)
        aTextoArq := FWTxt2Array(cString, 500)

        for nCont := 2 to len(aTextoArq) - 1
            if len(aRet) > nPos
                for nPos := 1 to len(aRet)
                    aadd(aImp, {nCont, aRet[nPos,1], substr(aTextoArq[nCont], aRet[nPos,2],aRet[nPos,3]- aRet[nPos,2])})
                next
            else
                exit
            endif
        next

        fclose(nHandle)
        fclose(nHandle2)

        DEFINE MSDIALOG oDlg2 FROM 0,0 TO 520,1115 PIXEL TITLE "Consulta de Francesinha - Arquivo em analise: " + alist[OLIST:nat,1]

        //Cria objeto de Fonte que será usado no Browse
        Define Font oFont Name 'Courier New' Size 0,-12

        for nCont := 1 to len(aRet) //--Apenas 16 colunas fixas
            aadd(aRet2, capital(subs(aRet[nCont,1],1,15))+space(20-len(alltrim(aRet[nCont,1]))))
            if upper(alltrim(aRet[nCont,1])) == "OCORRENCIA"
                aadd(xTam2, 150)
            else
                aadd(xTam2, 20)
            endif
        next
        SEB->(DbSetOrder(1))
        nVlrP := 0
        nQtTit:= 0
        for nCont := 2 to len(aTextoArq)-1
            xDado := {}
            nQtTit++ //--Soma a quantidade de titulos da francesinha
            for nPos := 1 to len(aRet)
                Do Case
                    Case aRet[nPos,4] = 2 //casas decimais
                        aadd(xDado, Transform(Val(substr(aTextoArq[nCont], aRet[nPos,2], aRet[nPos,3] - aRet[nPos,2]+1))/100,'@e 9,999,999,999.99'))
                        //--Adiciona o valor principal no Botao Valor total
                        if Alltrim(UPPER(aRet[nPos,1])) = 'VLR PRINCIPAL'
                            nVlrP += (Val(substr(aTextoArq[nCont], aRet[nPos,2], aRet[nPos,3] - aRet[nPos,2]+1))/100)
                        Endif
                    Case 'DATA' $ Upper(aRet[nPos,1])
                        xData := substr(aTextoArq[nCont], aRet[nPos,2], aRet[nPos,3] - aRet[nPos,2]+1)
                        xData := ctod(Subs(xData,1,2)+'/'+Subs(xData,3,2)+'/'+Subs(xData,5,2))
                        aadd(xDado, xData)
                    Case Upper(aRet[nPos,1]) = 'OCORRENCIA'
                        xCodRet := substr(aTextoArq[nCont], aRet[nPos,2], aRet[nPos,3] - aRet[nPos,2]+1)
                        xCodBco := substr(aTextoArq[nCont],166,3)
                        IF SEB->(MsSeek(xFilial('SEB')+xCodBco+xCodRet+' R'))
                            aadd(xDado, xCodRet + ' - ' +SEB->EB_DESCRI)
                        else
                            aadd(xDado, '99-OCORRENCIA NAO ENCONTRADA')
                        Endif
                    Otherwise
                        if aRet[nPos,3] - aRet[nPos,2] <= 0
                            aadd(xDado, 0)
                        else
                            aadd(xDado, substr(aTextoArq[nCont], aRet[nPos,2], aRet[nPos,3] - aRet[nPos,2]+1))
                        Endif
                Endcase
            next
            aadd(aList2, aclone(xDado))
        next

        oList2:= TCBROWSE():New (,,560,220,,;
            aRet2,;
            xTam2,;
            oDlg2,,,,,{||},,oFont,,,,,.F.,,.T.,,.F.,,,)

        oList2:SetArray(aList2)

        cTexto1 := ""

        // Ler as colunas do arquivo de retorno. Não há colunas fixas por necessidade dos bancos
        for nCont := 2 to len(aImp)
            if Empty(cTexto1)
                cTexto1 += "aList2[oList2:nAt," + StrZero(nCont-1, 2) + "]"
            else
                cTexto1 += ", aList2[oList2:nAt," + StrZero(nCont-1, 2) + "]"
            endif
        next

        cTexto1 := "{" + cTexto1 + "}"

        oList2:bLine := {||;
            &(cTexto1);
            } // COp

        oList2:DrawSelect()
        nVlrP  := "R$ "+ Alltrim(Transform(nVlrP,'@E 999,999,999,999.99')) // Somatória do valor principal
        nQtTit := "Qt.Tit "+ Alltrim(Transform(nQtTit,'@E 9,999,999')) // Quantidade de títulos
        @ 230,150 Button nVlrP      Size 70,18 PIXEL OF oDlg2
        @ 230,240 Button nQtTit     Size 70,18 PIXEL OF oDlg2
        @ 230,330 Button "Voltar"   Size 70,18 PIXEL OF oDlg2 Action(oDlg2:End())

        ACTIVATE MSDIALOG oDlg2 CENTERED
    Endif

return


/*/{Protheus.doc} CAFIN01E
description
@type function
@version
@author Luciano Garcia
@since 12/19/2024
@return variant, return_description
/*/
Static Function CAFIN01E()

    Local nCont := 0
    //Para legendas do Browse
    Local oOk := LoadBitmap(GetResources(), 'br_verde'   )
    Local oNO := LoadBitmap(GetResources(), 'br_vermelho')
    Local oBR := LoadBitmap(GetResources(), 'br_azul'    )

    Private aList := {}
    Private oList

    if type("OLIST") <> 'U'
        oList:Close()
    Endif

    aArquivos := Directory(cPasta+"*.*","D")

    nQtdArq := 0
    for nCont := 1 to len(aArquivos)
        if ! subs(aArquivos[nCont,1],1,1) $ '.' 
            If aArquivos[nCont][5] =="D" ;//!Right(UPPER(aArquivos[nCont,1]),4)$'.TXT' ;
                .OR. (aArquivos[nCont,3] >= dIni .AND. aArquivos[nCont,3] <= dFim)
                //(Right(UPPER(aArquivos[nCont,1]),4)$'.TXT' .AND. aArquivos[nCont,3] >= dIni .AND. aArquivos[nCont,3] <= dFim)
                aadd(aList, {aArquivos[nCont,1], "H", "", "PROTHEUS_JOBS", if(.T., oOk, oNO), dtoc(aArquivos[nCont,3]), aArquivos[nCont,4], "10", "0"})
                nQtdArq ++
            EndIf
        Endif
    next
    //------------------------------------------------------------------------
    //--Verifica se existem arquivos, caso contrario volta para a tela inicial
    //------------------------------------------------------------------------
    if len(aList) <= 0
        aadd(aList,{'PASTA EM BRANCO', '', '', '', '', '  /  /    ', '', '', ''})
    Else
        aSort(aList, , , {|x, y| x[6] > y[6]})
    Endif

    DEFINE MSDIALOG oDlg1 FROM 0,0 TO 590,1350 PIXEL TITLE "Consulta de Arquivos Cnab - Banco - " + Subs(Alltrim(cPastaRz),1,len(Alltrim(cPastaRz))-1) // FROM 30,0 TO 690,1355
    // Cria objeto de Fonte que será usado no Browse
    Define Font oFont Name 'Courier New' Size 0,-12


    nLinha := 260
    //--Dados de todos os arquivos enviados ao banco
    oList:= TCBROWSE():New (,,680,nLinha,,;//560,220
        {'', 'NomeJob', 'Lista', 'Documen', 'Autor job', 'Data início', 'HoraIníc', 'Duração (sec.)', 'Atraso (sec.)'},;
        {10,       150,      20,        40,          80,            40,         40,               40,              40},;
        oDlg1,,,,,{||},,oFont,,,,,.F.,,.T.,,.F.,,,)

    oList:BLDBLCLICK := {|| CAFIN01A()} //--Verifica se é pra chamar francesinha ou arquivo de remessa

    oList:SetArray(aList)

    //Monta a linha a ser exibida no Browse
    oList:bLine := {||{;
        if(aList[oList:nAt,1] == "PASTA EM BRANCO", oBR, if("ERRO" $ Upper(aList[oList:nAt,1]),oNO,oOk)),; // Status
        aList[oList:nAt,1],; // NomeJob
        "H"	,;            	 // Lista
        ""	,;            	 // Documen
        "PROTHEUS_JOBS"	,;   // Autor Job
        aList[oList:nAt,6],; // Data início
        aList[oList:nAt,7],; // HoraIníc.
        "10"            ,;   // Duração (sec.)
        "0"         }}       // Atraso (sec.)

    oList:DrawSelect()
    //--Adicionar a quantidade de arquivos
    nQtdArq := "Qt.Arq "+ Alltrim(Transform(nQtdArq,'@E 9,999,999')) // Quantidade de arquivos

    //--Chamado 001037 (03/12/2026): botao Importar Arquivo; botoes redistribuidos para caber os 7 na linha
    @ nLinha+08, 040 Button nQtdArq            Size 70,18 PIXEL OF oDlg1
    @ nLinha+08, 128 Button "Salvar Arq"       Size 70,18 PIXEL OF oDlg1 Action(CAFIN01F(cPasta+Upper(aList[oList:NAT,1])))
    @ nLinha+08, 216 Button "Importar Arquivo" Size 70,18 PIXEL OF oDlg1 Action(CAFIN01I())
    @ nLinha+08, 304 Button "Limpar Temp"      Size 70,18 PIXEL OF oDlg1 Action(CAFIN01G())
    @ nLinha+08, 392 Button "Voltar"           Size 70,18 PIXEL OF oDlg1 Action(CAFIN01C())
    @ nLinha+08, 480 Button "Filtrar Data"     Size 70,18 PIXEL OF oDlg1 Action(CAFIN01H())
    @ nLinha+08, 568 Button "Sair"             Size 70,18 PIXEL OF oDlg1 Action(fechar())

    ACTIVATE MSDIALOG oDlg1 //CENTERED

Return

/*/{Protheus.doc} CAFIN01F
description
@type function
@version
@author Luciano Garcia
@since 9/5/2025
@return variant, return_description
/*/
static Function CAFIN01F(cNomeArq)

    Local cMascara  := "Todos os arquivos|."
    Local cTitulo   := "Escolha o arquivo"
    Local nMascpad  := 0
    Local cDirini   := "\"
    Local lSalvar   := .F. //.T. = Salva || .F. = Abre
    Local nOpcoes   := GETF_LOCALHARD
    Local lArvore   := .F. // .T. = apresenta o árvore do servidor || .F. = não apresenta
    Local fileName  := cNomeArq
    Local targetDir
    Local success
    Local nCont     := 1

    If (GetRemoteType() == REMOTE_HTML)
        success:= (CpyS2TW(fileName, .T.) == 0)
    Else
        targetDir := cGetFile(cMascara, cTitulo, nMascpad, cDirIni, lSalvar, nOpcoes, lArvore)
        targetdir := substr(targetDir, 1, len(alltrim(targetDir)) - 1)
        cNomeArq2 := cNomeArq
        For nCont := 1 to len(cNomeArq)
            nPos := at('\',cNomeArq2)
            if nPos > 0
                cNomeArq2 := Alltrim(Subs(cNomeArq2, nPos + 1, len(cNomeArq)))
            Endif
        Next
        //targetDir += cNomeArq2 
        success:= CpyS2T(fileName, targetDir)
    Endif
 
    If (success)
        If (GetRemoteType() == 5)
            Alert("Arquivo ''" + cNomeArq + "' enviado para download. " + CRLF + "Verifique se o browser nao bloqueou o popup.")
        Else
            fwalertsuccess("Arquivo " + CHR(13) + CHR(13) + cNomeArq + CHR(13) + CHR(13) + " copiado com successo para " + targetDir + ".")
        EndIf
    Else
        fwalerterror("Erro ao copiar o arquivo ''" + CHR(13) + CHR(13) + cNomeArq + ".")
    Endif

return 

/*/{Protheus.doc} CAFIN01G
description Limpa arquivos temporarios da pasta temp
@type function
@version
@author Ajuste Patini
@since 21/01/2026
@return variant, return_description
/*/
Static Function CAFIN01G()

    Local cPastaTemp := GetTempPath()
    Local aArqTemp := {}
    Local nCont := 0
    Local nQtdDel := 0
    
    aArqTemp := Directory(cPastaTemp + "*.TXT")
    
    If Len(aArqTemp) > 0
        If MsgYesNo("Deseja deletar " + cValToChar(Len(aArqTemp)) + " arquivo(s) .TXT da pasta temporaria?", "Limpar Pasta Temp")
            For nCont := 1 to Len(aArqTemp)
                If File(cPastaTemp + aArqTemp[nCont,1])
                    If FErase(cPastaTemp + aArqTemp[nCont,1]) == 0
                        nQtdDel++
                    EndIf
                EndIf
            Next
            MsgInfo("Total de " + cValToChar(nQtdDel) + " arquivo(s) deletado(s).", "Limpeza Concluida")
        EndIf
    Else
        MsgInfo("Nenhum arquivo .TXT encontrado na pasta temporaria.", "Pasta Limpa")
    EndIf

Return

/*/{Protheus.doc} fechar
description
@type function
@version
@author LUCIANO GARCIA
@since 12/30/2024
@return variant, return_description
/*/
static function fechar()

    oDlg1:End()
    lContinua := .f.

return

/*/{Protheus.doc} CAFIN01H
Description: Função para realizar filtragem
na rotina
@type function
@version
@author Edson Bella - TOTVS
@since 02/02/2026
@return variant, return_description
/*/
Static Function CAFIN01H()
Local aParamBox := {}

AAdd(aParamBox, {1, "Data De:"  ,Ctod("  /  /  ")               , "@!","","","" , 070, .T.	})
AAdd(aParamBox, {1, "Data Até:"  ,Ctod("  /  /  ")               , "@!","","","" , 070, .T.	})

ParamBox(aParambox, ""	, , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
dIni := MV_PAR01
dFim := MV_PAR02

Return

/*/{Protheus.doc} CAFIN01I
Importar Arquivo: copia um arquivo CNAB da maquina do usuario para a pasta do servidor
que esta aberta na tela (a mesma pasta que a consulta lista).
- valida extensao (.TXT ou .RET, as que o processamento automatico do retorno le) e nome;
- avisa se a pasta aberta nao e uma pasta RECEBIDOS e se o arquivo ja esta em PROCESSADOS;
- pergunta antes de substituir arquivo de mesmo nome (o anterior so e apagado depois da copia certa);
- grava o nome em maiusculo, como os demais arquivos da pasta (o processamento le TXT/RET em maiusculo);
- registra a importacao no log do servidor (FWLogMsg, console.log).
@type function
@author TOTVS - Chamado 001037
@since 03/12/2026
/*/
Static Function CAFIN01I()

    Local cTitulo   := "Importar Arquivo"
    Local cDestDir  := AllTrim(cPasta)
    Local cLocal    := ""
    Local cDrive    := ""
    Local cDir      := ""
    Local cNome     := ""
    Local cExt      := ""
    Local cArqOri   := ""
    Local cArqUp    := ""
    Local cArqDest  := ""
    Local cBackup   := ""
    Local cTemp     := ""
    Local cPai      := ""
    Local cInval    := ""
    Local cLog      := ""
    Local cPastaVer := ""
    Local aInfo     := {}
    Local lOk       := .F.
    Local nI        := 0

    If Right(cDestDir, 1) <> "\"
        cDestDir += "\"
    EndIf
    //--pasta para as mensagens: EDI_CAOA > 2010 > AR > ... (com espacos a mensagem quebra a linha)
    cPastaVer := StrTran(SubStr(cDestDir, 2, Len(cDestDir) - 2), "\", " > ")

    //--Na raiz ainda nao ha filial, carteira e banco: o arquivo ficaria fora da estrutura da integracao bancaria
    If cDestDir == AllTrim(cPastaRz) .Or. cDestDir == AllTrim(cPastaRz) + "\"
        FWAlertWarning("Abra a pasta de destino (filial > AR ou AP > banco > pasta) antes de importar o arquivo.", cTitulo)
        Return
    EndIf

    cLocal := cGetFile("Arquivos CNAB (*.txt, *.ret)|*.txt;*.ret|Todos os arquivos (*.*)|*.*", "Selecione o arquivo CNAB a importar", 1, "C:\", .F., GETF_LOCALHARD, .F., .T.)
    If Empty(cLocal)
        Return
    EndIf

    SplitPath(cLocal, @cDrive, @cDir, @cNome, @cExt)
    cArqOri  := AllTrim(cNome) + AllTrim(cExt)
    cArqUp   := Upper(cArqOri)
    cArqDest := cDestDir + cArqUp

    //--Extensao: so as que o processamento automatico do retorno le
    If !(Upper(AllTrim(cExt)) $ ".TXT|.RET") .Or. Empty(cExt)
        FWAlertWarning("Extensão não aceita: " + IIf(Empty(cExt), "(sem extensão)", cExt) + CRLF + CRLF + ;
            "Selecione um arquivo .TXT ou .RET.", cTitulo)
        Return
    EndIf

    //--Nome: letras sem acento, numeros, ponto, hifen e sublinhado (sem espacos), ate 100 caracteres
    For nI := 1 To Len(cArqUp)
        If !(SubStr(cArqUp, nI, 1) $ "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")
            cInval += "[" + IIf(SubStr(cArqOri, nI, 1) == " ", "espaço", SubStr(cArqOri, nI, 1)) + "] "
        EndIf
    Next
    If Empty(cNome) .Or. Len(cArqUp) > 100 .Or. !Empty(cInval)
        FWAlertWarning("Nome de arquivo não aceito: " + cArqOri + CRLF + CRLF + ;
            IIf(Empty(cInval), "O nome deve ter de 1 a 100 caracteres.", "Caracteres não permitidos: " + AllTrim(cInval)) + CRLF + ;
            "Use só letras sem acento, números, ponto, hífen e sublinhado, sem espaços. Renomeie o arquivo e importe de novo.", cTitulo)
        Return
    EndIf

    //--Pasta fora do padrao de entrada (RECEBIDOS): so confirma, nao bloqueia
    If !("\RECEBIDOS\" $ Upper(cDestDir))
        If !MsgYesNo("A pasta aberta não é uma pasta RECEBIDOS:" + CRLF + cPastaVer + CRLF + CRLF + ;
                "O processamento automático do retorno lê os arquivos da pasta RETORNO\RECEBIDOS do banco." + CRLF + ;
                "Deseja importar para a pasta aberta mesmo assim?", cTitulo)
            Return
        EndIf
    EndIf

    //--Arquivo ja processado (mesmo nome na pasta PROCESSADOS ao lado): importar de novo repete o processamento
    If Right(Upper(cDestDir), 11) == "\RECEBIDOS\"
        cPai  := Left(cDestDir, Len(cDestDir) - 10)
        aInfo := Directory(cPai + "PROCESSADOS\" + cArqUp)
        If Len(aInfo) > 0
            If !MsgYesNo("Já existe um arquivo " + cArqUp + " na pasta PROCESSADOS (" + DToC(aInfo[1][3]) + " " + aInfo[1][4] + ")." + CRLF + ;
                    "Importar de novo fará o arquivo ser processado outra vez." + CRLF + CRLF + "Deseja continuar?", cTitulo)
                Return
            EndIf
        EndIf
    EndIf

    //--Mesmo nome na pasta de destino: pergunta antes de substituir
    aInfo := Directory(cArqDest)
    If Len(aInfo) > 0
        If !MsgYesNo("Já existe o arquivo " + cArqUp + " nesta pasta (" + DToC(aInfo[1][3]) + " " + aInfo[1][4] + ", " + ;
                cValToChar(aInfo[1][2]) + " bytes)." + CRLF + CRLF + "Deseja substituir pelo arquivo selecionado?", cTitulo)
            FWAlertInfo("Importação cancelada. O arquivo da pasta não foi alterado.", cTitulo)
            Return
        EndIf
        //--o anterior fica guardado ate a copia nova dar certo
        cBackup := cArqDest + "." + DToS(Date()) + StrTran(Time(), ":", "") + ".OLD"
        If FRename(cArqDest, cBackup) <> 0
            FWAlertError("Não foi possível substituir o arquivo " + cArqUp + " (em uso ou sem permissão, erro " + cValToChar(FError()) + ")." + CRLF + ;
                "Nada foi alterado.", cTitulo)
            Return
        EndIf
    EndIf

    //--Copia da maquina do usuario para o servidor, mantendo o nome como esta
    lOk := CpyT2S(cLocal, cDestDir, .F., .F.)

    //--Nome em maiusculo (em duas etapas: no Windows a troca so de maiuscula/minuscula e o mesmo arquivo)
    If lOk .And. !(cArqOri == cArqUp)
        cTemp := cDestDir + cArqUp + ".IMP1037"
        lOk := FRename(cDestDir + cArqOri, cTemp) == 0 .And. FRename(cTemp, cArqDest) == 0
    EndIf

    //--Confere o arquivo gravado
    If lOk
        aInfo := Directory(cArqDest)
        lOk := Len(aInfo) > 0 .And. aInfo[1][2] > 0
    EndIf

    cLog := "CAFINM01 Importar Arquivo | " + DToC(Date()) + " " + Time() + " | usuario " + AllTrim(cUserName) + ;
        " | origem " + cLocal + " | destino " + cArqDest + IIf(Empty(cBackup), "", " | substituiu o anterior")

    If lOk
        If !Empty(cBackup)
            FErase(cBackup)
        EndIf
        FWLogMsg("INFO", , "CAFINM01", "CAFINM01", , "IMPORTAR", cLog + " | OK")
        FWAlertSuccess("Arquivo importado com sucesso:" + CRLF + CRLF + cArqUp + CRLF + CRLF + "Pasta: " + cPastaVer, cTitulo)
        oDlg1:End() //--a tela volta na mesma pasta, ja com o arquivo na lista
    Else
        //--desfaz: tira o que ficou pela metade e devolve o anterior
        If File(cTemp)
            FErase(cTemp)
        EndIf
        If File(cDestDir + cArqOri)
            FErase(cDestDir + cArqOri)
        EndIf
        If !Empty(cBackup) .And. File(cBackup)
            FRename(cBackup, cArqDest)
        EndIf
        FWLogMsg("ERROR", , "CAFINM01", "CAFINM01", , "IMPORTAR", cLog + " | ERRO")
        FWAlertError("Não foi possível importar o arquivo " + cArqOri + " para a pasta " + cPastaVer + "." + CRLF + CRLF + ;
            "Verifique se o arquivo não está aberto em outro programa e se o WebAgent está ativo nesta máquina." + ;
            IIf(Empty(cBackup), "", CRLF + "O arquivo que já estava na pasta foi mantido."), cTitulo)
    EndIf

Return
