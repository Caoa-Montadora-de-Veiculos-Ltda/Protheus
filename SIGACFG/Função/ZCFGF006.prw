#include "totvs.ch"

#define ZCFG_PASTA  "G:\Meu Drive\Controle_Ambiente"
#define ZCFG_SEP    ";"
#define ZCFG_LOTE   500
#define ZCFG_EMP    "01"
#define ZCFG_FIL    "2010033001"
#define ZCFG_LOCK   "ZCFGF006"

/*/{Protheus.doc} ZCFGF006
Exporta para a pasta G:\Meu Drive\Controle_Ambiente (Google Drive) o inventário técnico do ambiente em arquivos CSV:
- REPOSITORIO_[AMB].CSV : fontes do RPO com data/hora da última alteração
- PATCH_[AMB].CSV       : histórico de patches aplicados no RPO
- PROCEDURE_[AMB].CSV   : versão e data das stored procedures (tabela TOP_SP)
[AMB] = PRD quando o environment contém "_PRD" ou é "PRIME"; caso contrário, HML.
Todas as linhas recebem DATA_REGISTRO e HORA_REGISTRO (data/hora da execução).
A rotina NUNCA cria nem recria a pasta e os arquivos: apenas edita os existentes, acrescentando as
linhas ao final, para preservar o arquivo (ID e compartilhamentos) no Google Drive. Se a pasta ou o
arquivo não existir, a ocorrência é informada e nada é gravado. Arquivo vazio recebe o cabeçalho antes
das linhas; para iniciar um novo ambiente, basta colocar o arquivo vazio na pasta.

Pode ser executada pelo menu ou como JOB (ONSTART do appserver.ini, StartJob ou Schedule).
Sem ambiente aberto (JOB ou SmartClient com programa inicial U_ZCFGF006), abre o Grupo 01 /
Filial 2010033001. Em JOB, a unidade G: passa a ser a do servidor onde o AppServer está rodando
(precisa estar montada para o usuário do serviço) e as mensagens vão para o log (FWLogMsg).
@type Function
@author Felizardo Luiz
@since 16/10/2026
@version 1.3
@param aParam, array, parâmetros recebidos do Schedule (não utilizados; empresa/filial são fixas)
@example
    [ONSTART]
    JOBS=JOB_ZCFGF006
    [JOB_ZCFGF006]
    MAIN=U_ZCFGF006
    ENVIRONMENT=<environment>
/*/
User Function ZCFGF006(aParam)
    Local lJob     := IsBlind()
    Local lAbriu   := .F.
    Local cAmb     := ""
    Local cSufixo  := ""
    Local cMsg     := ""
    Local aResumo  := {}
    Local aReg     := {}
    Local nI       := 0

    If lJob
        zLog("INFO", "Início da execução em modo JOB.")
    EndIf

    // Sem ambiente aberto (JOB ou SmartClient com programa inicial U_ZCFGF006): abre Grupo/Filial fixos
    If Type("cEmpAnt") <> "C" .Or. Empty(cEmpAnt)
        RpcSetType(3)
        If !RpcSetEnv(ZCFG_EMP, ZCFG_FIL)
            zAviso(lJob, "ERROR", "Falha ao abrir o ambiente - Grupo " + ZCFG_EMP + " / Filial " + ZCFG_FIL + ".")
            RpcClearEnv()
            Return Nil
        EndIf
        lAbriu := .T.
    EndIf

    If lJob
        zLog("INFO", "Ambiente em uso - Grupo " + cEmpAnt + " / Filial " + cFilAnt + ".")
    EndIf

    // Impede duas execuções simultâneas (menu e/ou job)
    If !LockByName(ZCFG_LOCK, .F., .F.)
        zAviso(lJob, "ERROR", "A rotina já está em execução por outro usuário ou processo.")
    ElseIf !ExistDir(ZCFG_PASTA) // a pasta nunca é criada pela rotina
        zAviso(lJob, "ERROR", "Pasta " + ZCFG_PASTA + " não encontrada ou sem acesso. Verifique se o Google Drive está montado.")
        UnLockByName(ZCFG_LOCK, .F., .F.)
    Else
        cAmb    := zRetAmb()
        cSufixo := cAmb + ".CSV"

        // Data/hora do registro calculadas uma única vez para que os três arquivos tenham o mesmo carimbo
        aReg    := {zFmtValor(Date()), Time()}

        If lJob
            aResumo := zExpTudo(cSufixo, aReg)
        Else
            Processa({|| aResumo := zExpTudo(cSufixo, aReg)}, "ZCFGF006 - Inventário do ambiente " + cAmb, "Processando...", .F.)
        EndIf

        UnLockByName(ZCFG_LOCK, .F., .F.)

        For nI := 1 To Len(aResumo)
            cMsg += aResumo[nI] + CRLF
        Next nI

        zAviso(lJob, "INFO", "Ambiente: " + AllTrim(GetEnvServer()) + " (" + cAmb + ")" + CRLF + CRLF + cMsg)
    EndIf

    If lJob
        zLog("INFO", "Fim da execução em modo JOB.")
    EndIf

    If lAbriu
        RpcClearEnv()
    EndIf
Return Nil

/*/{Protheus.doc} zAviso
Exibe a mensagem na tela (execução pelo menu) ou grava no log (execução como JOB).
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param lJob, logical, indica execução sem interface
@param cSeveridade, character, INFO ou ERROR
@param cMsg, character, mensagem
@return Nil
/*/
Static Function zAviso(lJob, cSeveridade, cMsg)
    If lJob
        zLog(cSeveridade, StrTran(cMsg, CRLF, " | "))
    ElseIf cSeveridade == "ERROR"
        MsgStop(cMsg, "ZCFGF006")
    Else
        MsgInfo(cMsg, "ZCFGF006")
    EndIf
Return Nil

/*/{Protheus.doc} zLog
Grava mensagem no log do AppServer via FWLogMsg.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cSeveridade, character, INFO, WARN, ERROR, FATAL ou DEBUG
@param cMsg, character, mensagem
@return Nil
/*/
Static Function zLog(cSeveridade, cMsg)
    FWLogMsg(cSeveridade, , "ZCFGF006", , , , "[ZCFGF006] " + cMsg, , , {})
Return Nil

/*/{Protheus.doc} zRegua
Define o tamanho da régua de processamento (somente com interface).
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param nTotal, numeric, total de incrementos
@return Nil
/*/
Static Function zRegua(nTotal)
    If !IsBlind()
        ProcRegua(nTotal)
    EndIf
Return Nil

/*/{Protheus.doc} zInc
Incrementa a régua de processamento (somente com interface).
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cMsg, character, mensagem exibida na régua
@return Nil
/*/
Static Function zInc(cMsg)
    If !IsBlind()
        IncProc(cMsg)
    EndIf
Return Nil

/*/{Protheus.doc} zExpTudo
Executa as três exportações e devolve o resumo de cada uma.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cSufixo, character, sufixo do nome dos arquivos ([AMB].CSV)
@param aReg, array, {data do registro, hora do registro}
@return array, mensagens de resultado de cada exportação
/*/
Static Function zExpTudo(cSufixo, aReg)
    Local aResumo := {}

    aAdd(aResumo, zExpRepo(ZCFG_PASTA + "\REPOSITORIO_" + cSufixo, aReg))
    aAdd(aResumo, zExpPatch(ZCFG_PASTA + "\PATCH_" + cSufixo, aReg))
    aAdd(aResumo, zExpProc(ZCFG_PASTA + "\PROCEDURE_" + cSufixo, aReg))
Return aResumo

/*/{Protheus.doc} zExpRepo
Gera o CSV com a lista de fontes compilados no RPO e a data/hora da última alteração.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cArquivo, character, caminho completo do arquivo CSV
@param aReg, array, {data do registro, hora do registro}
@return character, mensagem de resultado
/*/
Static Function zExpRepo(cArquivo, aReg)
    Local aCab    := {"FONTE", "LINGUAGEM", "MODO_COMPILACAO", "DATA_ALTERACAO", "HORA_ALTERACAO"}
    Local aLinhas := {}
    Local aFontes := {}
    Local aInfo   := {}
    Local cHora   := ""
    Local nTotal  := 0
    Local nI      := 0

    zRegua(1)
    zInc("Lendo a lista de fontes do repositório...")

    aFontes := GetSrcArray("*")
    ASort(aFontes)
    nTotal  := Len(aFontes)

    zRegua(Int(nTotal / ZCFG_LOTE) + 1)

    For nI := 1 To nTotal
        If nI % ZCFG_LOTE == 0
            zInc("Repositório: " + cValToChar(nI) + " de " + cValToChar(nTotal))
        EndIf

        // GetApoInfo: [1] nome, [2] linguagem, [3] modo de compilação, [4] data, [5] hora (build >= 7.00.090818P)
        aInfo := GetApoInfo(aFontes[nI])

        If ValType(aInfo) == "A" .And. Len(aInfo) >= 4
            cHora := ""
            If Len(aInfo) >= 5
                cHora := zFmtValor(aInfo[5])
            EndIf
            aAdd(aLinhas, {aInfo[1], aInfo[2], zDescModo(aInfo[3]), aInfo[4], cHora})
        Else
            aAdd(aLinhas, {aFontes[nI], "", "", "", ""})
        EndIf
    Next nI
Return zGravaCsv(cArquivo, aCab, aLinhas, "fontes", aReg)

/*/{Protheus.doc} zExpPatch
Gera o CSV com o histórico de patches aplicados no RPO (GetRpoLog), com uma linha por
programa contido em cada patch.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cArquivo, character, caminho completo do arquivo CSV
@param aReg, array, {data do registro, hora do registro}
@return character, mensagem de resultado
/*/
Static Function zExpPatch(cArquivo, aReg)
    Local aCab      := {"DATA_APLICACAO", "HORA_APLICACAO", "NOME_PATCH", "NOME_PROGRAMA", "APLICADO_FORCADO"}
    Local aLinhas   := {}
    Local aLog      := {}
    Local aPatches  := {}
    Local aPatch    := {}
    Local aProgs    := {}
    Local aDtHrApl  := {}
    Local cDataApl  := ""
    Local cHoraApl  := ""
    Local cPatch    := ""
    Local cForcado  := ""
    Local nI        := 0
    Local nJ        := 0

    zRegua(1)
    zInc("Lendo o histórico de patches do repositório...")

    aLog := GetRpoLog()

    If ValType(aLog) == "A"
        aPatches := zLstPatch(aLog)

        zRegua(Len(aPatches) + 1)

        For nI := 1 To Len(aPatches)
            aPatch := aPatches[nI]

            If ValType(aPatch) <> "A" .Or. Len(aPatch) < 6
                Loop
            EndIf

            zInc("Patch " + cValToChar(nI) + " de " + cValToChar(Len(aPatches)))

            // [1] nome do patch; [4] data de aplicação; a partir de [7] vêm os programas {nome, data},
            // seguidos do lógico "aplicado forçado" e do tipo do patch
            cPatch   := zFmtValor(aPatch[1])
            aDtHrApl := zSepDtHr(aPatch[4])
            cDataApl := aDtHrApl[1]
            cHoraApl := aDtHrApl[2]
            cForcado := ""
            For nJ := 7 To Len(aPatch)
                If ValType(aPatch[nJ]) == "L"
                    cForcado := zFmtValor(aPatch[nJ])
                EndIf
            Next nJ

            aProgs := zLstProgs(aPatch)

            For nJ := 1 To Len(aProgs)
                aAdd(aLinhas, {cDataApl, cHoraApl, cPatch, aProgs[nJ], cForcado})
            Next nJ
        Next nI
    EndIf
Return zGravaCsv(cArquivo, aCab, aLinhas, "programas em patches", aReg)

/*/{Protheus.doc} zSepDtHr
Separa data e hora da aplicação do patch (GetRpoLog, posição [4]). O TDN documenta apenas
"data de aplicação"; quando o valor vier como texto com a hora junto (ex.: "20261016 19:29:00",
"16/10/2026 19:29:00" ou "2026-10-16T19:29:00"), a hora é separada. Se vier como Date, não há
hora disponível e a coluna fica vazia.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param xValor, variant, data de aplicação retornada por GetRpoLog
@return array, {data formatada DD/MM/AAAA, hora}
/*/
Static Function zSepDtHr(xValor)
    Local cData := ""
    Local cHora := ""
    Local cVal  := ""
    Local nPos  := 0

    If ValType(xValor) == "C"
        cVal := AllTrim(xValor)
        If SubStr(cVal, 11, 1) == "T"
            cVal := Left(cVal, 10) + " " + SubStr(cVal, 12)
        EndIf

        nPos := At(" ", cVal)
        If nPos > 0
            cData := Left(cVal, nPos - 1)
            cHora := AllTrim(SubStr(cVal, nPos + 1))
        Else
            cData := cVal
        EndIf

        // Data no formato AAAAMMDD ou AAAA-MM-DD é convertida para DD/MM/AAAA
        cVal := StrTran(cData, "-", "")
        If Len(cVal) == 8 .And. !Empty(SToD(cVal))
            cData := zFmtValor(SToD(cVal))
        Else
            cData := zFmtValor(cData)
        EndIf
        cHora := zFmtValor(cHora)
    Else
        cData := zFmtValor(xValor)
    EndIf
Return {cData, cHora}

/*/{Protheus.doc} zLstProgs
Extrai os nomes dos programas de um patch retornado por GetRpoLog. Os programas ficam a partir
da posição [7], cada um no formato {nome, data}; trata também o caso de a posição conter a
lista inteira de programas.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param aPatch, array, dados de um patch retornado por GetRpoLog
@return array, nomes dos programas contidos no patch
/*/
Static Function zLstProgs(aPatch)
    Local aProgs := {}
    Local nI     := 0
    Local nJ     := 0

    For nI := 7 To Len(aPatch)
        If ValType(aPatch[nI]) == "A" .And. Len(aPatch[nI]) > 0
            If ValType(aPatch[nI][1]) == "A"
                For nJ := 1 To Len(aPatch[nI])
                    If ValType(aPatch[nI][nJ]) == "A" .And. Len(aPatch[nI][nJ]) > 0
                        aAdd(aProgs, aPatch[nI][nJ][1])
                    EndIf
                Next nJ
            Else
                aAdd(aProgs, aPatch[nI][1])
            EndIf
        EndIf
    Next nI
Return aProgs

/*/{Protheus.doc} zLstPatch
Extrai a lista de patches do retorno de GetRpoLog. A documentação descreve aLog[2] como a
quantidade e aLog[3] como os dados do patch; trata tanto aLog[3] contendo a lista de patches
quanto um patch por posição a partir de aLog[3].
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param aLog, array, retorno de GetRpoLog()
@return array, lista de patches (cada item no formato descrito em GetRpoLog)
/*/
Static Function zLstPatch(aLog)
    Local aPatches := {}
    Local nI       := 0

    If Len(aLog) >= 3
        If ValType(aLog[3]) == "A" .And. Len(aLog[3]) > 0 .And. ValType(aLog[3][1]) == "A"
            aPatches := aLog[3]
        Else
            For nI := 3 To Len(aLog)
                aAdd(aPatches, aLog[nI])
            Next nI
        EndIf
    EndIf
Return aPatches

/*/{Protheus.doc} zExpProc
Gera o CSV com a versão e data das stored procedures do Protheus (tabela de controle TOP_SP).
As colunas são lidas dinamicamente da tabela, pois a TOP_SP não pertence ao dicionário (SX2/SX3)
e não há API de framework para consultá-la.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param cArquivo, character, caminho completo do arquivo CSV
@param aReg, array, {data do registro, hora do registro}
@return character, mensagem de resultado
/*/
Static Function zExpProc(cArquivo, aReg)
    Local aCab     := {}
    Local aCampos  := {}
    Local aLinhas  := {}
    Local aLinha   := {}
    Local aIgnorar := {"D_E_L_E_T_", "R_E_C_N_O_", "R_E_C_D_E_L_"}
    Local cAlias   := ""
    Local cQuery   := ""
    Local cCampo   := ""
    Local nPosDel  := 0
    Local nI       := 0

    zRegua(1)
    zInc("Lendo o controle de stored procedures (TOP_SP)...")

    // If !TCCanOpen("TOP_SP")
    //     Return "PROCEDURE: tabela TOP_SP não encontrada no banco de dados - arquivo não gerado."
    // EndIf

    cQuery := "SELECT * FROM U_CXZLUY_PR.TOP_SP ORDER BY 1"
    cQuery := ChangeQuery(cQuery)
    cAlias := GetNextAlias()
    MPSysOpenQuery(cQuery, cAlias)

    For nI := 1 To (cAlias)->(FCount())
        cCampo := AllTrim((cAlias)->(FieldName(nI)))
        If cCampo == "D_E_L_E_T_"
            nPosDel := nI
        EndIf
        If AScan(aIgnorar, cCampo) == 0
            aAdd(aCab, cCampo)
            aAdd(aCampos, nI)
        EndIf
    Next nI

    While !(cAlias)->(Eof())
        // Respeita a exclusão lógica caso a tabela possua D_E_L_E_T_
        If nPosDel == 0 .Or. Empty((cAlias)->(FieldGet(nPosDel)))
            aLinha := {}
            For nI := 1 To Len(aCampos)
                aAdd(aLinha, (cAlias)->(FieldGet(aCampos[nI])))
            Next nI
            aAdd(aLinhas, aLinha)
        EndIf
        (cAlias)->(DbSkip())
    EndDo

    (cAlias)->(DbCloseArea())
Return zGravaCsv(cArquivo, aCab, aLinhas, "procedures", aReg)

/*/{Protheus.doc} zGravaCsv
Acrescenta as linhas ao final de um CSV existente, separado por ponto e vírgula, prefixando cada
linha com DATA_REGISTRO e HORA_REGISTRO. O arquivo nunca é criado nem recriado: se não existir,
devolve mensagem de erro sem gravar.
@type Function
@author Felizardo Luiz
@since 16/10/2026
@param cArquivo, character, caminho completo do arquivo
@param aCab, array, nomes das colunas (sem as colunas de registro)
@param aLinhas, array, linhas (cada linha é um array de valores)
@param cDescricao, character, descrição dos registros para a mensagem de resultado
@param aReg, array, {data do registro, hora do registro}
@return character, mensagem de resultado
/*/
Static Function zGravaCsv(cArquivo, aCab, aLinhas, cDescricao, aReg)
    Local cRet     := ""
    Local cPrefixo := zLinhaCsv(aReg) + ZCFG_SEP

    zInc("Gravando " + cArquivo + "...")

    If File(cArquivo, , .F.)
        cRet := zAnexaCsv(cArquivo, aCab, aLinhas, cPrefixo)
        If Empty(cRet)
            cRet := cArquivo + " - " + cValToChar(Len(aLinhas)) + " " + cDescricao + " acrescentados"
        EndIf
    Else
        cRet := "Arquivo " + cArquivo + " não encontrado - nenhuma linha gravada (a rotina não cria o arquivo)."
    EndIf
Return cRet

/*/{Protheus.doc} zAnexaCsv
Acrescenta linhas ao final de um CSV existente. Usa FOpen/FSeek/FWrite porque a FWFileWriter
não documenta modo de inclusão no final do arquivo (append) e o FOpen não cria nem trunca o arquivo.
Se o arquivo estiver vazio, grava antes o cabeçalho. A gravação é feita em blocos para reduzir o
número de escritas, que podem ser na estação do usuário.
@type Function
@author Felizardo Luiz
@since 19/10/2026
@param cArquivo, character, caminho completo do arquivo existente
@param aCab, array, nomes das colunas (sem as colunas de registro)
@param aLinhas, array, linhas (cada linha é um array de valores)
@param cPrefixo, character, colunas DATA_REGISTRO e HORA_REGISTRO já formatadas, com separador
@return character, vazio em caso de sucesso ou a mensagem de erro
/*/
Static Function zAnexaCsv(cArquivo, aCab, aLinhas, cPrefixo)
    Local cRet    := ""
    Local cBuffer := ""
    Local nHandle := -1
    Local nTam    := 0
    Local nI      := 0

    nHandle := FOpen(cArquivo, 1, , .F.) // 1 = somente gravação (FO_WRITE); .F. = mantém maiúsculas

    If nHandle < 0
        cRet := "Falha ao abrir " + cArquivo + " para inclusão de linhas: erro " + cValToChar(FError())
    Else
        nTam := FSeek(nHandle, 0, 2) // 2 = posiciona no final do arquivo (FS_END) e devolve o tamanho

        If nTam < 0
            cRet := "Falha ao posicionar no final de " + cArquivo + ": erro " + cValToChar(FError())
        Else
            If nTam == 0
                cBuffer := "DATA_REGISTRO" + ZCFG_SEP + "HORA_REGISTRO" + ZCFG_SEP + zLinhaCsv(aCab) + CRLF
            EndIf

            For nI := 1 To Len(aLinhas)
                cBuffer += cPrefixo + zLinhaCsv(aLinhas[nI]) + CRLF
                If nI % ZCFG_LOTE == 0 .Or. nI == Len(aLinhas)
                    If FWrite(nHandle, cBuffer) < Len(cBuffer)
                        cRet := "Falha ao gravar em " + cArquivo + ": erro " + cValToChar(FError())
                        Exit
                    EndIf
                    cBuffer := ""
                EndIf
            Next nI
        EndIf

        FClose(nHandle)
    EndIf
Return cRet

/*/{Protheus.doc} zLinhaCsv
Monta uma linha CSV a partir de um array de valores.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param aValores, array, valores da linha
@return character, linha formatada
/*/
Static Function zLinhaCsv(aValores)
    Local cLinha := ""
    Local nI     := 0

    For nI := 1 To Len(aValores)
        If nI > 1
            cLinha += ZCFG_SEP
        EndIf
        cLinha += zFmtValor(aValores[nI])
    Next nI
Return cLinha

/*/{Protheus.doc} zFmtValor
Converte qualquer valor em texto seguro para CSV (sem separador, aspas ou quebras de linha).
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param xValor, variant, valor a converter
@return character, valor formatado (datas em DD/MM/AAAA)
/*/
Static Function zFmtValor(xValor)
    Local cTipo := ValType(xValor)
    Local cRet  := ""

    Do Case
        Case cTipo $ "CM"
            cRet := AllTrim(xValor)
        Case cTipo == "D"
            If !Empty(xValor)
                cRet := StrZero(Day(xValor), 2) + "/" + StrZero(Month(xValor), 2) + "/" + StrZero(Year(xValor), 4)
            EndIf
        Case cTipo == "N"
            cRet := cValToChar(xValor)
        Case cTipo == "L"
            If xValor
                cRet := "SIM"
            Else
                cRet := "NAO"
            EndIf
    EndCase

    cRet := StrTran(cRet, ZCFG_SEP, ",")
    cRet := StrTran(cRet, '"', "'")
    cRet := StrTran(cRet, Chr(13), " ")
    cRet := StrTran(cRet, Chr(10), " ")
Return cRet

/*/{Protheus.doc} zDescModo
Classifica o fonte pelo modo de compilação retornado por GetApoInfo:
BUILD_USER (1) = CUSTOMIZADO; demais modos (BUILD_FULL, BUILD_PARTNER, BUILD_PATCH) = PADRAO.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@param xModo, variant, modo de compilação (numérico ou texto, conforme a build)
@return character, "CUSTOMIZADO" ou "PADRAO"
/*/
Static Function zDescModo(xModo)
    Local cRet  := "PADRAO"
    Local cTipo := ValType(xModo)

    If cTipo == "N"
        If xModo == 1
            cRet := "CUSTOMIZADO"
        EndIf
    ElseIf cTipo == "C"
        If "USER" $ Upper(xModo) .Or. AllTrim(xModo) == "1"
            cRet := "CUSTOMIZADO"
        EndIf
    EndIf
Return cRet

/*/{Protheus.doc} zRetAmb
Identifica o ambiente (PRD ou HML) pelo nome do environment, seguindo a convenção do projeto.
@type Static Function
@author Felizardo Luiz
@since 16/10/2026
@return character, "PRD" ou "HML"
/*/
Static Function zRetAmb()
    Local cEnv := Upper(AllTrim(GetEnvServer()))
    Local cAmb := "HML"

    If "_PRD" $ cEnv .Or. cEnv == "PRIME"
        cAmb := "PRD"
    EndIf
Return cAmb
