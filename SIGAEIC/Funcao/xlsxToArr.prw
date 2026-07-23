#include 'TOTVS.CH'
#include "shell.ch"

/*/{Protheus.doc} xlsxToArr
Efetua a conversao para csv da primeira planilha passada como parametro
@type function
@version 1.00 
@author walterfcarvalho
@since 16/08/2020
@param cArq, character, Nome do arquivo xlsx a ser convertido
@param cIdPlan, character, Indice da planilha a ser convertida, a primeira planilha é 1
@param cDelimiter, character, Delimitador a ser utilizado na conversão, o padrão é ","
@param lMoveToServer, logical, Indica se o arquivo convertido deve ser movido para o servidor
@return array, Array com os dados da planilha convertida
/*/
User function xlsxToArr(cArq, cIdPlan, cDelimiter, lMoveToServer as logical) as array

    Local   oProcess      := nil as object
    Local   aRes          := nil as array
    Local   lEnd          := .F. as logical

    Default cIdPlan       := "1"
    Default cArq          := ""
    Default cDelimiter    := ","
    Default lMoveToServer := .F.

    oProcess := MsNewProcess():New({|lEnd| aRes:= Converter(cArq, cIdPlan, cDelimiter, @oProcess, @lEnd, lMoveToServer)},"Extraindo dados da planilha XLSX","Efetuando a leitura do arquivo xlsx...", .T.)
        oProcess:Activate()

Return aRes

/*/{Protheus.doc} Converter
Converte o arquivo xlsx para csv e retorna um array com os dados da planilha convertida
@type function
@version 1.00 
@author walterfcarvalho
@since 16/08/2020
@param cArq, character, Nome do arquivo xlsx a ser convertido
@param cIdPlan, character, Indice da planilha a ser convertida, a primeira planilha é 1
@param cDelimiter, character, Delimitador a ser utilizado na conversão, o padrão é ","
@param oProcess, object, Objeto de processo
@param lEnd, logical, Indica se o processo foi encerrado
@param lMoveToServer, logical, Indica se o arquivo convertido deve ser movido para o servidor
@return array, Array com os dados da planilha convertida
/*/
Static Function Converter(cArq as character, cIdPlan as character, cDelimiter as character, oProcess as object, lEnd as logical, lMoveToServer as logical) as array

    Local   oFile        := Nil               as object
    Local   i            := 1                 as integer
    Local   nPassos      := 0                 as integer
    Local   cLinha       := ""                as character
    Local   nShell       := 0                 as integer
    Local   cMsgHead     := "xlsxToArr()"     as character
    Local   cExe         := "xlsxToCsv.exe"   as character
    Local   cArqCsv      := ""                as character
    Local   cArqTmp      := ""                as character
    Local   cArqOri      := ""                as character
    Local   aLines       := {}                as array
    Local   aRes         := {}                as array
    Local   aLinha       := {}                as array
    Local   aPrm         := {}                as array
    Local   lManterVazio := .T.               as logical

    Private aRtPrm       := {}                as array

    //setar o delimitador 
    If cDelimiter <> ";"
       cDelimiter := ","		
    EndIf

    // Se nao enviar cArq, abre dialogo para escolher o arquivo
    If Empty(cArq) = .T.
        aAdd(aPrm, {6, "Arquivo", Space(1024), "", "", "", 90, .F., "Planilha Excel|*.xlsx|Arquivo Excel 2003|*.xls", Strtran(GetTempPath(), "\AppData\Local\Temp\", "")})
        aAdd(aPrm, {1, "Planilha (primeira é 1)", "01",   "@E 99",   "", "", "", 50, .T.})
        
        If ParamBox(aPrm, "Dados do embarque:", aRtPrm, , , , , , , , 50, .T.) = .T.
            cArq    := aRtPrm[1]
            cIdPlan := AllTrim(cValToChar(aRtPrm[2]))
        Else
            ApMsgStop("Importacao Cancelada:", cMsgHead)
            Return aRes
        EndIf
    EndIf

    // Gere o nome do arquivo CSV temporario
    cArqCsv := GetTempPath() + zArqSemExt(cArq) + ".csv"
    cArqTmp := GetTempPath() + zArqSemExt(cArq) + ".tmp"

    FErase(cArqCsv)
    FErase(cArqTmp)

    // Valida se o arquivo informado existe
    If File(cArq,/*nWhere*/,.T.) = .F.
        ApMsgStop("Arquivo não encontrado:" + cArq, cMsgHead)
        Return aRes
    EndIf

    oProcess:SetRegua1(4)
    oProcess:SetRegua2(2)

    oProcess:IncRegua1("1/4 Baixar xlsxTocsv.exe")
    oProcess:IncRegua2("")

    // Pega do servidor o arquivo que vai converter o xlsx  para csv
    If CpyS2T("\system\xlsxtocsv.exe", GetClientDir(), .F., .F.) = .F.
        ApMsgStop('Não foi possível baixar o conversor do servidor, em "\system\"' + cExe, cMsgHead)
        Return aRes
    EndIf

    oProcess:IncRegua1("2/4 Arq CSV temporario")
    oProcess:SetRegua2(20)

    nShell := Shellexecute('open', '"' + GetClientDir() + cExe + '"', '"' + Alltrim(cArq) + '" "' + cIdPlan + '" "' + cDelimiter + '" ' , GetClientDir(), 0)

    If nShell <= 32
        ApMsgStop("Não foi possível efetuar a conversão do arquivo." + cArq, cMsgHead)
        Return aRes
    EndIf

    While File(cArqCsv) = .F.
        nPassos += 1

        if lEnd = .T.    //VERIFICAR SE NÃO CLICOU NO BOTAO CANCELAR
            ApMsgStop("Processo cancelado pelo usuário." + cArq, cMsgHead)
            Return aRes
        EndIf

        If nPassos = 50
            ApMsgStop("A conversão excedeu o tempo limite para o arquivo" + cArq, cMsgHead)
            Return aRes
        EndIf

        oProcess:IncRegua2("Convertendo arquivo...")

        If nShell <= 32
            ApMsgStop("Não foi possível efetuar a conversão do arquivo." + cArq, cMsgHead)
            Return aRes
        Else
            Sleep(500)
        EndIf
    End

    If lMoveToServer
        If !Dir("\IMPCSV")
            If !MkDir("\IMPCSV")
                ApMsgStop('Não foi possível criar o diretório no servidor' + "\IMPCSV\", cMsgHead)
                Return aRes
            EndIf
        EndIf

        cArqOri := cArqCsv
        If !CpyT2S(cArqCsv, "\IMPCSV", .F., .F.)
            ApMsgStop('Não foi possível enviar o arquivo para o servidor' + cArqCsv, cMsgHead)
            Return aRes
        EndIf

        cArqCsv := "\IMPCSV\" + zArqSemExt(cArq) + ".csv"
    EndIf

    oFile := FWFileReader():New(cArqCsv)

    If oFile:Open() = .F.
        ApMsgStop("Não foi possível efetuar a leitura do arquivo." + cArq, cMsgHead)
        Return aRes
    EndIf

    aLines := oFile:GetAllLines()

    if lEnd = .T.   //VERIFICAR SE NÃO CLICOU NO BOTAO CANCELAR
        ApMsgStop("Processo cancelado pelo usuário." + cArq, cMsgHead)
        Return aRes
    EndIf

    oProcess:IncRegua1("3/4 Ler Arquivo CSV")
    oProcess:SetRegua2(Len(aLines))

    For i:=1 to len(aLines)

        if lEnd = .T.    //VERIFICAR SE NÃO CLICOU NO BOTAO CANCELAR
            ApMsgStop("Processo cancelado pelo usuário." + cArq, cMsgHead)
            Return {}
        EndIf
        
        if i % 10 = 0
            oProcess:IncRegua2("Lendo registro " + CvalToChar(i) + " de " + cValToCHar(Len(aLines)) )
        EndIf            

        cLinha  := aLines[i]

        If !Empty(cLinha)
            cLinha := StrTran(cLinha, '"', '')
            aLinha := Separa(cLinha, ",", lManterVazio)

            If Len(aLinha) > 0
                aAdd(aRes, aLinha)
            EndIf    
        EndIf
    Next

    oFile:Close()

    oProcess:IncRegua1("4/4 Remove temporarios")
    oProcess:SetRegua2(1)
    oProcess:IncRegua2("")

    FErase(cArqOri)
    FErase(cArqCsv)
    FErase(cArqTmp)
Return aRes

/*/{Protheus.doc} zArqSemExt
Retorna o nome do arquivo sem a extensão
@type function
@version 1.00 
@author walterfcarvalho
@since 16/08/2020
@param cArq, character, Nome do arquivo
@return character, Nome do arquivo sem a extensão
/*/
Static Function zArqSemExt(cArq as character) as character

    Local i          := 1 as integer
    Local nPosPonto  := 1 as integer
    Local nPosBarra  := 1 as integer

    For i:= Len(cArq) to 1 step -1
        if Substr(cArq, i) = "."
            nPosPonto := i
            Exit
        EndIf
    Next

    For i:= Len(cArq) to 1 step -1
        if Substr(cArq, i) = "\"
            nPosBarra := i
            Exit
        EndIf
    Next    

Return  Substr(cArq, nPosBarra + 1, nPosPonto - nPosBarra -1)
